class_name GuideScreen
extends CanvasLayer
# 책임: 메인 화면의 가이드 창. 탭(GuideText.TABS)마다 GuideText가 데이터에서 만든 줄을 보여 준다.
# open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

@export var run: RunData
@export var combo_table: ComboTable
@export var font_size: int = 10
## 제목·여러 줄 묶음 사이 빈 칸(px).
@export var block_gap: float = 6.0
@export var head_color: Color = Color(1, 0.86, 0.5)
## 묶음 이름(스킬 종류 등) 색.
@export var sub_color: Color = Color(0.62, 0.85, 1.0)
## 줄바꿈 폭(px). 한글이 단어 가운데서 끊기지 않게 단어 단위로 직접 나눈다.
@export var wrap_width: float = 536.0
@export var text_color: Color = Color(0.78, 0.78, 0.86)
@export var row_color: Color = Color(0.95, 0.95, 1.0)
@export var good_color: Color = Color(0.55, 1.0, 0.6)
@export var bad_color: Color = Color(1.0, 0.5, 0.5)

var _tabs: ListTabs = ListTabs.new()

@onready var list: VBoxContainer = $Root/Panel/Scroll/Margin/List
@onready var scroll: ScrollContainer = $Root/Panel/Scroll
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	UiSkin.header($Root/Panel/Title)
	PadScroll.attach(scroll)
	UiSkin.frame($Root/Back)
	hide()
	close_button.pressed.connect(close)
	_tabs.setup(GuideText.TABS, font_size)
	_tabs.changed.connect(func(_i: int) -> void: _redraw())
	$Root/Panel.add_child(_tabs)
	$Root/Panel.move_child(_tabs, 1)


func open() -> void:
	_tabs.reset()
	_redraw()
	show()
	close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_redraw()


func _redraw() -> void:
	for i in range(list.get_child_count() - 1, -1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()
	for entry in GuideText.section(_tabs.current_tab, combo_table, run, RunManager.MODES):
		# 제목과 묶음 이름 앞에는 빈 칸을 둬서 덩어리가 나뉘어 보이게.
		if list.get_child_count() > 0 and entry["kind"] in [GuideText.HEAD, GuideText.SUB]:
			var gap: Control = Control.new()
			gap.custom_minimum_size.y = block_gap
			list.add_child(gap)
		list.add_child(_label(entry))
	scroll.scroll_vertical = 0


func _label(entry: Dictionary) -> Label:
	var label: Label = Label.new()
	label.text = _wrapped(entry["text"])
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size + (2 if entry["kind"] == GuideText.HEAD else 0))
	var colors: Dictionary = {GuideText.HEAD: head_color, GuideText.SUB: sub_color, GuideText.TEXT: text_color, GuideText.GOOD: good_color, GuideText.BAD: bad_color}
	label.add_theme_color_override("font_color", colors.get(entry["kind"], row_color))
	return label


## 줄마다 단어 단위로 나눈다. "· " 항목은 이어지는 줄을 글자 시작 위치에 맞춰 들여 쓴다.
func _wrapped(text: String) -> String:
	var out: PackedStringArray = []
	var font: Font = list.get_theme_default_font()
	for row in text.split("\n"):
		# 한 줄에 들어가면 그대로 둔다(wrap_words는 칸 띄움을 한 칸으로 줄인다).
		if font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= wrap_width:
			out.append(row)
			continue
		var wrapped: String = TextWrap.wrap_words(row, font, font_size, wrap_width)
		out.append(wrapped.replace("\n", "\n   ") if row.begins_with("·") else wrapped)
	return "\n".join(out)
