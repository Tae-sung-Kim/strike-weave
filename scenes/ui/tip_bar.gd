class_name TipBar
extends Label
# 책임: 화면 아래쪽에 "지금 가리킨/포커스한 항목의 설명"을 보여 준다. 툴팁은 마우스로만 뜨므로, 패드·키보드로 포커스가 가면 같은 설명이 여기에 나온다.

@export var lines_shown: int = 3


func _ready() -> void:
	add_theme_font_size_override("font_size", 8)
	add_theme_color_override("font_color", Color(0.78, 0.8, 0.88))
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	custom_minimum_size = Vector2(0, 11.0 * lines_shown)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## panel(VBox) 안의 before 바로 위에 막대를 만들어 붙인다.
static func attach(panel: Control, before: Control) -> TipBar:
	var bar: TipBar = TipBar.new()
	panel.add_child(bar)
	panel.move_child(bar, before.get_index())
	return bar


## control에 포커스가 가거나 마우스가 올라가면 text(여러 줄이면 한 줄로 이어 붙임)를 보여 준다.
func bind(control: Control, info: String) -> void:
	var one_line: String = info.replace("\n", "  ·  ")
	control.focus_entered.connect(func() -> void: text = one_line)
	control.mouse_entered.connect(func() -> void: text = one_line)
