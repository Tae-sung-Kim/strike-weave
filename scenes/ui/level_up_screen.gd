extends CanvasLayer
# 책임: 레벨업 선택지 카드를 보여 주고 고른 번호를 알린다. 게임이 멈춘 동안 동작한다(PROCESS_MODE_ALWAYS).
# 칸이 다 찬 상태에서 새 스킬을 고르면 교체할 칸을 고르는 단계를 거친다(취소하면 카드로 돌아감).
# 카드와 칸 버튼은 Godot 도형(Button + ColorRect)으로 코드에서 만든다.

@export var card_size: Vector2 = Vector2(120, 72)
@export var slot_button_size: Vector2 = Vector2(64, 48)
@export var swatch_size: Vector2 = Vector2(10, 10)
@export var swatch_offset: Vector2 = Vector2(4, 4)
@export var card_font_size: int = 10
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
		cards.add_child(_make_button(_texts[i], choice.skill.effect_color if choice.skill != null else fallback_color, card_size, _on_card_pressed.bind(i)))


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


func _make_button(text: String, color: Color, size: Vector2, on_pressed: Callable) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = size
	button.text = text
	button.add_theme_font_size_override("font_size", card_font_size)
	button.pressed.connect(on_pressed)
	var swatch: ColorRect = ColorRect.new()
	swatch.size = swatch_size
	swatch.position = swatch_offset
	swatch.color = color
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(swatch)
	return button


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
