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
## 카드가 차례로 튀어나오는 시간과 카드 사이 간격, 제목이 내려오는 거리.
@export var card_pop_time: float = 0.22
@export var card_pop_stagger: float = 0.07
@export var title_drop: float = 16.0
## 새 스킬 색이 없을 때(강화 카드도 스킬 색을 쓴다).
@export var fallback_color: Color = Color(0.6, 0.6, 0.6)
## 글자는 번역 키(translations/strings.csv).
@export var pick_title: String = "LEVELUP_PICK"
@export var slot_title: String = "LEVELUP_SLOT"
@export var cancel_text: String = "CANCEL"
## 레벨업 화면이 뜰 때 화면 번쩍임(처음 투명도, 사라지는 시간)과 빛줄기가 나타나는 시간.
@export var flash_alpha: float = 0.6
@export var flash_time: float = 0.35
@export var rays_fade_time: float = 0.4
## 카드가 뜬 뒤 이 시간(초) 동안은 클릭·키 입력을 무시한다(이동 연타 중 잘못 고르는 것 방지).
@export var input_guard_time: float = 1.0

var _choices: Array = []
var _texts: PackedStringArray = []
var _slots: Array = []
var _picked: int = -1
var _title_tween: Tween
var _title_y: float
var _flash_tween: Tween
var _opened_msec: int = 0

@onready var title: Label = $Root/Title
@onready var cards: HBoxContainer = $Root/Cards
@onready var flash: ColorRect = $Root/Flash
@onready var rays: Control = $Root/Rays


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_title_y = title.position.y
	hide()
	Events.level_up_offered.connect(_on_level_up_offered)


func _on_level_up_offered(choices: Array, texts: PackedStringArray, slots: Array) -> void:
	_choices = choices
	_texts = texts
	_slots = slots
	show()
	_show_cards()
	_drop_title()
	_play_flash()


func _show_cards() -> void:
	_clear()
	title.text = tr(pick_title)
	for i in _choices.size():
		var choice: LevelUp.Choice = _choices[i]
		cards.add_child(_make_button(_texts[i], choice.skill.color() if choice.skill != null else fallback_color, card_size, _on_card_pressed.bind(i), choice.skill))
	_pop_cards()


## 교체할 칸 고르기: 칸마다 키와 스킬 이름, 끝에 취소.
func _show_slots(choice: LevelUp.Choice) -> void:
	_clear()
	title.text = tr(slot_title) % choice.skill.title()
	for i in _slots.size():
		var skill: SkillData = _slots[i]
		var key: String = _key_text(Player.SKILL_ACTIONS[i]) if i < Player.SKILL_ACTIONS.size() else ""
		var text: String = "%s\n%s" % [key, skill.title() if skill != null else "-"]
		cards.add_child(_make_button(text, skill.color() if skill != null else fallback_color, slot_button_size, _on_slot_pressed.bind(i)))
	cards.add_child(_make_button(tr(cancel_text), fallback_color, slot_button_size, _show_cards))
	_pop_cards()


## text의 첫 줄은 작은 금색 머리글, 나머지는 본문. skill이 있으면 태그를 맨 아래에 적는다.
func _make_button(text: String, color: Color, size: Vector2, on_pressed: Callable, skill: SkillData = null) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = size
	button.pivot_offset = size / 2.0
	button.pressed.connect(func() -> void:
		if InputGuard.is_open_for_input(_opened_msec, Time.get_ticks_msec(), input_guard_time):
			on_pressed.call())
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
	if skill != null and not skill.combo_tags().is_empty():
		var tags: Label = _make_label(skill.tag_text(" · "), &"LabelSmall", Vector2(0, size.y - 16.0), size.x)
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


## 카드가 아주 작게 시작해 차례로 튀어나온다. hover와 같은 Tween 칸(meta)을 써서 겹치지 않는다(골라도 그 자리에서 이어 커짐).
func _pop_cards() -> void:
	_opened_msec = Time.get_ticks_msec()
	cards.modulate.a = 0.5
	get_tree().create_timer(input_guard_time, true, false, true).timeout.connect(func() -> void: cards.modulate.a = 1.0)
	var i: int = 0
	for child in cards.get_children():
		var card: Button = child as Button
		# 0이면 입력 변환이 역행렬을 못 만들 수 있어 아주 작게 시작한다.
		card.scale = Vector2.ONE * 0.01
		var tween: Tween = card.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(card_pop_stagger * i)
		tween.tween_property(card, "scale", Vector2.ONE, card_pop_time)
		card.set_meta(&"hover_tween", tween)
		i += 1


func _drop_title() -> void:
	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()
	title.position.y = _title_y - title_drop
	title.modulate.a = 0.0
	_title_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_title_tween.tween_property(title, "position:y", _title_y, card_pop_time)
	_title_tween.tween_property(title, "modulate:a", 1.0, card_pop_time)


## 카드 하나에 Tween 하나: 새로 시작하기 전에 이전 것을 끊는다.
func _hover(button: Button, to: float) -> void:
	# 카드를 지울 때(remove_child) 나가는 신호가 와도 트리 밖에서는 Tween을 만들지 않는다.
	if not button.is_inside_tree():
		return
	button.set_meta(&"rest_scale", to)  # ButtonFeel이 눌렀다 뗄 때 이 크기로 돌아온다
	if button.has_meta(&"hover_tween"):
		var old: Tween = button.get_meta(&"hover_tween")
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


## 화면이 하얗게 번쩍이고 빛줄기가 서서히 나타난다(같은 Tween 하나, 이전 것은 끊는다).
func _play_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	flash.color.a = flash_alpha
	rays.modulate.a = 0.0
	_flash_tween = create_tween().set_parallel()
	_flash_tween.tween_property(flash, "color:a", 0.0, flash_time).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(rays, "modulate:a", 1.0, rays_fade_time)
