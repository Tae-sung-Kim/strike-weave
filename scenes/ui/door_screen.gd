class_name DoorScreen
extends CanvasLayer
# 책임: 방을 클리어한 뒤 다음 방의 속성 지역(문)을 고르게 한다. Events.door_offered를 받아 카드를 만들고 고른 번호를 door_chosen으로 알린다.
# 게임이 멈춘 동안 동작한다(PROCESS_MODE_ALWAYS). 카드는 Button + 색 띠 + Label을 코드로 만든다(레벨업 화면과 같은 방식).

@export var card_size: Vector2 = Vector2(140, 96)
@export var band_height: float = 6.0
@export var head_color: Color = Color(1, 0.86, 0.5)
@export var hover_scale: float = 1.06
@export var card_pop_time: float = 0.2
@export var card_pop_stagger: float = 0.07
## 글자는 번역 키(translations/strings.csv).
@export var title_text: String = "DOOR_TITLE"
## 열린 뒤 이 시간(초) 동안은 선택 입력을 무시한다(연타 방지).
@export var input_guard_time: float = 1.0

var _tween: Tween
var _opened_msec: int = 0

@onready var title: Label = $Root/Title
@onready var cards: HBoxContainer = $Root/Cards


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.door_offered.connect(_on_door_offered)


func _on_door_offered(zones: Array) -> void:
	_opened_msec = Time.get_ticks_msec()
	for c in cards.get_children():
		cards.remove_child(c)
		c.queue_free()
	title.text = tr(title_text)
	for i in zones.size():
		cards.add_child(_make_card(zones[i] as RoomZone, i))
	show()
	(cards.get_child(0) as Button).grab_focus()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for i in cards.get_child_count():
		var card: Button = cards.get_child(i)
		card.modulate.a = 0.0
		_tween.tween_property(card, "modulate:a", 1.0, card_pop_time).set_delay(i * card_pop_stagger)


func _make_card(zone: RoomZone, index: int) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = card_size
	button.pivot_offset = card_size / 2.0
	button.pressed.connect(_on_card_pressed.bind(index))
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(func() -> void: button.scale = Vector2.ONE * hover_scale)
	button.focus_exited.connect(func() -> void: button.scale = Vector2.ONE)
	var band: ColorRect = ColorRect.new()
	band.position = Vector2(1, 1)
	band.size = Vector2(card_size.x - 2.0, band_height)
	band.color = zone.color
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(band)
	var head: Label = _label(tr(zone.display_name), Vector2(0, band_height + 8.0), "")
	head.add_theme_color_override("font_color", head_color)
	button.add_child(head)
	button.add_child(_label(tr(zone.hint), Vector2(0, card_size.y * 0.5), "LabelSmall"))
	return button


func _label(text: String, pos: Vector2, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.position = pos
	label.size = Vector2(card_size.x, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if variation != &"":
		label.theme_type_variation = variation
	return label


func _on_card_pressed(index: int) -> void:
	if not InputGuard.is_open_for_input(_opened_msec, Time.get_ticks_msec(), input_guard_time):
		return
	hide()
	Events.door_chosen.emit(index)
