class_name TipBar
extends PanelContainer
# 책임: 창 아래쪽에 "지금 가리킨/포커스한 항목의 설명"을 카드로 보여 준다. 툴팁은 마우스로만 뜨므로, 패드·키보드로 포커스가 가면 같은 설명이 여기에 나온다.
# 첫 줄 = 제목(금색), 나머지 줄 = 설명(이어 붙여 두 줄까지). 비어 있으면 안내 글자.

@export var min_height: float = 52.0
@export var accent_color: Color = Color(0.95, 0.8, 0.35)
@export var hint_key: String = "TIP_HINT"

var _title: Label = Label.new()
var _body: Label = Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, min_height)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.11, 0.16, 0.95)
	style.border_color = Color(0.32, 0.38, 0.55)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(3)
	style.content_margin_left = 10
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 11)
	_title.add_theme_color_override("font_color", accent_color)
	_body.add_theme_font_size_override("font_size", 10)
	_body.add_theme_color_override("font_color", Color(0.78, 0.8, 0.88))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(300, 24)
	_body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_title)
	column.add_child(_body)
	add_child(column)
	show_info("")


## panel(VBox) 안의 before 바로 위에 카드를 만들어 붙인다.
static func attach(panel: Control, before: Control) -> TipBar:
	var bar: TipBar = TipBar.new()
	panel.add_child(bar)
	panel.move_child(bar, before.get_index())
	return bar


## 첫 줄은 제목, 나머지는 설명. 빈 글자면 안내.
func show_info(info: String) -> void:
	var lines: PackedStringArray = info.split("\n", false)
	if lines.is_empty():
		_title.text = ""
		_body.text = tr(hint_key)
		_body.add_theme_color_override("font_color", Color(0.5, 0.52, 0.6))
		return
	_title.text = lines[0]
	_body.text = "  ·  ".join(lines.slice(1))
	_body.add_theme_color_override("font_color", Color(0.78, 0.8, 0.88))


## control에 포커스가 가거나 마우스가 올라가면 info를 보여 준다.
func bind(control: Control, info: String) -> void:
	control.focus_entered.connect(show_info.bind(info))
	control.mouse_entered.connect(show_info.bind(info))
