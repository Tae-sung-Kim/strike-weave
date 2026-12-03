extends CanvasLayer
# 책임: 레벨업 선택지 카드를 보여 주고 고른 번호를 알린다. 게임이 멈춘 동안 동작한다(PROCESS_MODE_ALWAYS).
# 카드는 Godot 도형(Button + ColorRect)으로 코드에서 만든다.

@export var card_size: Vector2 = Vector2(120, 72)
@export var swatch_size: Vector2 = Vector2(10, 10)
@export var swatch_offset: Vector2 = Vector2(4, 4)
@export var card_font_size: int = 10
## 새 스킬 색이 없을 때(강화 카드도 스킬 색을 쓴다).
@export var fallback_color: Color = Color(0.6, 0.6, 0.6)

@onready var cards: HBoxContainer = $Root/Cards


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.level_up_offered.connect(_on_level_up_offered)


func _on_level_up_offered(choices: Array, texts: PackedStringArray) -> void:
	for child in cards.get_children():
		child.queue_free()
	for i in choices.size():
		cards.add_child(_make_card(choices[i], texts[i], i))
	show()


func _make_card(choice: LevelUp.Choice, text: String, index: int) -> Button:
	var card: Button = Button.new()
	card.custom_minimum_size = card_size
	card.text = text
	card.add_theme_font_size_override("font_size", card_font_size)
	card.pressed.connect(_on_card_pressed.bind(index))
	var swatch: ColorRect = ColorRect.new()
	swatch.size = swatch_size
	swatch.position = swatch_offset
	swatch.color = choice.skill.effect_color if choice.skill != null else fallback_color
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(swatch)
	return card


func _on_card_pressed(index: int) -> void:
	hide()
	Events.level_up_chosen.emit(index)
