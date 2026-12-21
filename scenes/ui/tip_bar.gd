class_name TipBar
extends PanelContainer
# 책임: 창 아래쪽에 "지금 가리킨/포커스한 항목의 설명"을 카드로 보여 준다. 툴팁은 마우스로만 뜨므로, 패드·키보드로 포커스가 가면 같은 설명이 여기에 나온다.
# 제목(금색)과 설명을 한 줄에 나란히 보여 높이를 줄인다(길면 설명 끝을 줄임표로 자름). 비어 있으면 안내 글자.

@export var min_height: float = 24.0
## 설명이 길어 줄바꿈되면 이 높이까지 늘어나고, 넘치면 스크롤한다.
@export var max_height: float = 48.0
@export var accent_color: Color = Color(0.95, 0.8, 0.35)
@export var hint_key: String = "TIP_HINT"

var _title: Label = Label.new()
var _body: Label = Label.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _column: HBoxContainer = HBoxContainer.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, min_height)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = Color(0.1, 0.11, 0.16, 0.95)
	style.border_color = Color(0.32, 0.38, 0.55)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(3)
	style.content_margin_left = 10
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	add_theme_stylebox_override("panel", style)
	var column: HBoxContainer = _column
	column.add_theme_constant_override("separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 10)
	_title.add_theme_color_override("font_color", accent_color)
	_body.add_theme_font_size_override("font_size", 10)
	_body.add_theme_color_override("font_color", Color(0.78, 0.8, 0.88))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(100, 0)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_title)
	column.add_child(_body)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	PadScroll.attach(_scroll)
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	add_child(_scroll)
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
		_title.hide()
		_body.text = tr(hint_key)
		_body.add_theme_color_override("font_color", Color(0.5, 0.52, 0.6))
		return
	_title.text = lines[0]
	_title.show()
	_body.text = "  ·  ".join(lines.slice(1))
	_body.add_theme_color_override("font_color", Color(0.78, 0.8, 0.88))
	_fit_height.call_deferred()


## 글자 높이에 맞춰 카드 높이를 정한다(max_height까지, 넘치면 스크롤).
func _fit_height() -> void:
	_scroll.custom_minimum_size.y = clampf(_column.get_combined_minimum_size().y, min_height - 6.0, max_height)
	_scroll.scroll_vertical = 0

## control에 포커스가 가거나 마우스가 올라가면 info를 보여 준다.
func bind(control: Control, info: String) -> void:
	control.focus_entered.connect(show_info.bind(info))
	control.mouse_entered.connect(show_info.bind(info))


## 언어를 바꾸면 이전 언어로 남은 설명을 지운다(다음에 올리면 새 언어로 다시 나온다).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		show_info("")
