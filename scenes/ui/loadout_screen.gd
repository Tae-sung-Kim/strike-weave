extends CanvasLayer
# 책임: 웨이브 사이 정비 화면. 가방에서 룬·스킬을 고르고 칸을 누르면 끼운다(규칙은 Loadout). 다 되면 loadout_closed로 결과를 돌려준다.
# RunManager가 게임을 멈추고 loadout_offered로 칸·가방 복사본을 준다. 이 화면은 멈춘 동안에도 돈다.

@export var slot_size: Vector2 = Vector2(84, 56)
@export var bag_size: Vector2 = Vector2(72, 40)
@export var band_height: float = 5.0
@export var head_color: Color = Color(1, 0.86, 0.5)
@export var empty_color: Color = Color(0.45, 0.45, 0.5)
## 고른 가방 아이템 표시(금테 + 밝게 + 살짝 크게).
@export var selected_scale: float = 1.1
@export var selected_border: Color = Color(1, 0.86, 0.5)
@export var selected_modulate: Color = Color(1.3, 1.3, 1.3)
## 끼웠을 때 소리(Sfx id).
@export var equip_sfx: StringName = &"level_up"
## 튀어나오기 시작 크기(0이면 입력 변환이 역행렬을 못 만들 수 있어 아주 작게).
@export var pop_start_scale: float = 0.01
@export var pop_time: float = 0.2
## 글자는 번역 키(translations/strings.csv).
@export var pick_hint: String = "LOADOUT_PICK_HINT"
@export var slot_hint: String = "LOADOUT_SLOT_HINT"
@export var empty_rune_hint: String = "LOADOUT_RUNE_NEEDS_SKILL"
@export var empty_bag_text: String = "LOADOUT_BAG_EMPTY"
@export var fuse_hint: String = "FUSE_HINT"
@export var fuse_none_hint: String = "FUSE_NONE"
@export var fuse_owned_hint: String = "FUSE_OWNED"
@export var fuse_done_hint: String = "FUSE_DONE"
@export var fuse_on_text: String = "FUSE_BUTTON"
@export var fuse_off_text: String = "FUSE_CANCEL"
## 조합 성공 소리(Sfx id).
@export var fuse_sfx: StringName = &"combo"

var _slots: Array[SkillData] = []
var _bag: Array[Resource] = []
var _selected: int = -1
## 조합 모드: 스킬 두 개를 고른다(칸·가방). 고른 첫 번째 자리(Loadout.SLOT/BAG, 번호), 없으면 x = -1.
var _fusing: bool = false
var _fuse_first: Vector2i = Vector2i(-1, -1)
var _fusions: Array[FusionRecipe] = []

@onready var hint: Label = $Root/Hint
@onready var slot_row: HBoxContainer = $Root/Slots
@onready var bag_row: HFlowContainer = $Root/Bag
@onready var done_button: Button = $Root/Done
@onready var fuse_button: Button = $Root/Fuse


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	done_button.pressed.connect(_finish)
	fuse_button.pressed.connect(_toggle_fuse)
	Events.loadout_offered.connect(_on_loadout_offered)


func _on_loadout_offered(slots: Array, bag: Array, fusions: Array) -> void:
	_slots.assign(slots)
	_bag.assign(bag)
	_fusions.assign(fusions)
	_set_fusing(false)
	_selected = -1
	show()
	_rebuild()
	_pop(slot_row)
	_pop(bag_row)


func _rebuild() -> void:
	_clear(slot_row)
	_clear(bag_row)
	for i in _slots.size():
		var skill: SkillData = _slots[i]
		var key: String = _key_text(Player.SKILL_ACTIONS[i]) if i < Player.SKILL_ACTIONS.size() else ""
		var text: String = "%s\n%s" % [key, skill.title() if skill != null else "-"]
		var button: Button = _make_button(text, skill.color() if skill != null else empty_color, slot_size, _on_slot_pressed.bind(i))
		if _fusing and _fuse_first == Vector2i(Loadout.SLOT, i):
			_mark(button, slot_size)
		slot_row.add_child(button)
	for i in _bag.size():
		var button: Button = _make_button(_item_text(_bag[i]), _item_color(_bag[i]), bag_size, _on_bag_pressed.bind(i))
		if (not _fusing and i == _selected) or (_fusing and _fuse_first == Vector2i(Loadout.BAG, i)):
			_mark(button, bag_size)
		bag_row.add_child(button)
	if _bag.is_empty():
		var label: Label = Label.new()
		label.text = tr(empty_bag_text)
		label.theme_type_variation = &"LabelSmall"
		bag_row.add_child(label)
	if _fusing:
		hint.text = tr(fuse_hint)
	else:
		hint.text = tr(slot_hint) % _item_name(_bag[_selected]) if _selected >= 0 else tr(pick_hint)


## 고른 것 표시: 금테 + 밝게 + 살짝 크게.
func _mark(button: Button, size: Vector2) -> void:
	button.scale = Vector2.ONE * selected_scale
	button.modulate = selected_modulate
	var frame: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(2)
	style.border_color = selected_border
	frame.add_theme_stylebox_override("panel", style)
	frame.size = size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(frame)


func _on_bag_pressed(index: int) -> void:
	if _fusing:
		_fuse_pick(Vector2i(Loadout.BAG, index))
		return
	_selected = -1 if _selected == index else index
	_rebuild()


func _on_slot_pressed(slot: int) -> void:
	if _fusing:
		_fuse_pick(Vector2i(Loadout.SLOT, slot))
		return
	if _selected < 0:
		return
	if Loadout.equip(_slots, _bag, _selected, slot):
		Sfx.play(equip_sfx)
		_selected = -1
		_rebuild()
		_pop(slot_row.get_child(slot))
	else:
		hint.text = tr(empty_rune_hint)


func _toggle_fuse() -> void:
	_set_fusing(not _fusing)
	_rebuild()


## 조합 모드 켜기·끄기. 조합표가 비면 버튼을 숨긴다.
func _set_fusing(on: bool) -> void:
	_fusing = on
	_fuse_first = Vector2i(-1, -1)
	_selected = -1
	fuse_button.text = fuse_off_text if on else fuse_on_text
	fuse_button.visible = not _fusions.is_empty()


## 조합 모드에서 스킬 하나를 골랐다. 두 번째면 조합해 본다(같은 것을 다시 누르면 고르기 취소).
func _fuse_pick(p: Vector2i) -> void:
	if _fuse_first.x < 0:
		if Loadout.pick_item(_slots, _bag, p) != null:
			_fuse_first = p
			_rebuild()
		return
	if p == _fuse_first:
		_fuse_first = Vector2i(-1, -1)
		_rebuild()
		return
	var first: Vector2i = _fuse_first
	var result: SkillData = Loadout.fuse(_slots, _bag, _fuse_first, p, _fusions)
	if result == null:
		_fuse_first = Vector2i(-1, -1)
		_rebuild()
		var known: SkillData = Fusion.find(Loadout.pick_item(_slots, _bag, first), Loadout.pick_item(_slots, _bag, p), _fusions)
		hint.text = tr(fuse_owned_hint if known != null else fuse_none_hint)
		return
	Sfx.play(fuse_sfx)
	_set_fusing(false)
	_rebuild()
	hint.text = tr(fuse_done_hint) % result.title()
	_pop(bag_row.get_child(bag_row.get_child_count() - 1))


func _finish() -> void:
	hide()
	Events.loadout_closed.emit(_slots, _bag)


## 첫 줄은 작은 금색 머리글, 나머지는 본문. 위에 색 띠.
func _make_button(text: String, color: Color, size: Vector2, on_pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = size
	button.pivot_offset = size / 2.0
	button.pressed.connect(on_pressed)
	var band: ColorRect = ColorRect.new()
	band.position = Vector2(1, 1)
	band.size = Vector2(size.x - 2.0, band_height)
	band.color = color
	button.add_child(band)
	var lines: PackedStringArray = text.split("\n", true, 1)
	var head: Label = _make_label(lines[0], Vector2(0, band_height + 2.0), size.x)
	head.add_theme_color_override("font_color", head_color)
	button.add_child(head)
	if lines.size() > 1:
		button.add_child(_make_label(lines[1], Vector2(0, band_height + 16.0), size.x))
	for c in button.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func _make_label(text: String, at: Vector2, width: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = &"LabelSmall"
	label.position = at
	label.size = Vector2(width, 0.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _item_text(item: Resource) -> String:
	return tr("LOADOUT_RUNE_ITEM" if item is ElementData else "LOADOUT_SKILL_ITEM") % _item_name(item)


func _item_name(item: Resource) -> String:
	return (item as SkillData).title() if item is SkillData else tr("RUNE_NAME") % tr((item as ElementData).display_name)


func _item_color(item: Resource) -> Color:
	return (item as SkillData).color() if item is SkillData else (item as ElementData).color


## 아주 작게 시작해 튀어나온다(0이면 입력 변환이 역행렬을 못 만들 수 있다).
func _pop(node: Control) -> void:
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2.ONE * pop_start_scale
	node.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(node, "scale", Vector2.ONE, pop_time)


func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null:
			return key_event.as_text_physical_keycode()
	return ""
