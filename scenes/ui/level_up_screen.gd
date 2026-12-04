extends CanvasLayer
# 책임: 레벨업 선택지 카드를 보여 주고 고른 번호를 알린다. 게임이 멈춘 동안 동작한다(PROCESS_MODE_ALWAYS).
# 칸이 다 찬 상태에서 새 스킬을 고르면 교체할 칸을 고르는 단계를 거친다(취소하면 카드로 돌아감).
# 카드와 칸 버튼은 Godot 도형(Button + 색 띠 + Label)으로 코드에서 만든다. 마우스·키보드로 고르면 카드가 살짝 커진다.

@export var card_size: Vector2 = Vector2(128, 96)
@export var slot_button_size: Vector2 = Vector2(72, 56)
## 카드 위쪽 스킬 색 띠 높이.
@export var band_height: float = 5.0
@export var head_color: Color = Color(1, 0.86, 0.5)
@export var tag_color: Color = Color(0.65, 0.65, 0.75)
@export var hover_scale: float = 1.06
@export var hover_time: float = 0.08
## 새 스킬 색이 없을 때(강화 카드도 스킬 색을 쓴다).
@export var fallback_color: Color = Color(0.6, 0.6, 0.6)
@export var pick_title: String = "레벨 업! 하나를 고르세요"
@export var slot_title: String = "%s: 어느 칸과 바꿀까요?"
@export var cancel_text: String = "취소"

var _choices: Array = []
var _texts: PackedStringArray = []
var _slots: Array = []
var _picked: int = -1

@onready var title: Label = $Root/Title
@onready var cards: HBoxContainer = $Root/Cards


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.level_up_offered.connect(_on_level_up_offered)


func _on_level_up_offered(choices: Array, texts: PackedStringArray, slots: Array) -> void:
	_choices = choices
	_texts = texts
	_slots = slots
	_show_cards()
	show()


func _show_cards() -> void:
	_clear()
	title.text = pick_title
	for i in _choices.size():
		var choice: LevelUp.Choice = _choices[i]
		cards.add_child(_make_button(_texts[i], choice.skill.effect_color if choice.skill != null else fallback_color, card_size, _on_card_pressed.bind(i), choice.skill))


## 교체할 칸 고르기: 칸마다 키와 스킬 이름, 끝에 취소.
func _show_slots(choice: LevelUp.Choice) -> void:
	_clear()
	title.text = slot_title % choice.skill.display_name
	for i in _slots.size():
		var skill: SkillData = _slots[i]
		var key: String = _key_text(Player.SKILL_ACTIONS[i]) if i < Player.SKILL_ACTIONS.size() else ""
		var text: String = "%s\n%s" % [key, skill.display_name if skill != null else "-"]
		cards.add_child(_make_button(text, skill.effect_color if skill != null else fallback_color, slot_button_size, _on_slot_pressed.bind(i)))
	cards.add_child(_make_button(cancel_text, fallback_color, slot_button_size, _show_cards))


## text의 첫 줄은 작은 금색 머리글, 나머지는 본문. skill이 있으면 태그를 맨 아래에 적는다.
func _make_button(text: String, color: Color, size: Vector2, on_pressed: Callable, skill: SkillData = null) -> Button:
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
	var head: Label = _make_label(lines[0], &"LabelSmall", Vector2(0, band_height + 4.0), size.x)
	head.add_theme_color_override("font_color", head_color)
	button.add_child(head)
	if lines.size() > 1:
		var body: Label = _make_label(lines[1], &"", Vector2(0, size.y * 0.5 - 8.0), size.x)
		button.add_child(body)
	if skill != null and not skill.tags.is_empty():
		var tags: Label = _make_label(" · ".join(skill.tags), &"LabelSmall", Vector2(0, size.y - 16.0), size.x)
		tags.add_theme_color_override("font_color", tag_color)
		button.add_child(tags)
	for c in button.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.mouse_entered.connect(_hover.bind(button, hover_scale))
	button.focus_entered.connect(_hover.bind(button, hover_scale))
	button.mouse_exited.connect(_hover.bind(button, 1.0))
	button.focus_exited.connect(_hover.bind(button, 1.0))
	return button


func _make_label(text: String, variation: StringName, at: Vector2, width: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.position = at
	label.size = Vector2(width, 0.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## 카드 하나에 Tween 하나: 새로 시작하기 전에 이전 것을 끊는다.
func _hover(button: Button, to: float) -> void:
	# 카드를 지울 때(remove_child) 나가는 신호가 와도 트리 밖에서는 Tween을 만들지 않는다.
	if not button.is_inside_tree():
		return
	var old: Tween = button.get_meta(&"hover_tween", null)
	if old != null and old.is_valid():
		old.kill()
	var tween: Tween = button.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * to, hover_time)
	button.set_meta(&"hover_tween", tween)


func _clear() -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()


func _on_card_pressed(index: int) -> void:
	var choice: LevelUp.Choice = _choices[index]
	var slots: Array[SkillData] = []
	slots.assign(_slots)
	if LevelUp.needs_slot(choice, slots):
		_picked = index
		_show_slots(choice)
		return
	_finish(index, -1)


func _on_slot_pressed(slot: int) -> void:
	_finish(_picked, slot)


func _finish(index: int, slot: int) -> void:
	hide()
	Events.level_up_chosen.emit(index, slot)


func _key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null:
			return key_event.as_text_physical_keycode()
	return ""
