class_name ConfirmDialog
extends ModalPanel
# 책임: 되돌릴 수 없는 일(조합·합성) 전에 묻는 확인 창. 무엇이 들어가는지(줄), 경고(빨강), 확인/취소.
# 확인을 누르면 open()에 넘긴 할 일을 부른다. 첫 포커스는 취소(실수로 바로 하지 않게). Esc·취소는 닫기만.

const WARN_COLOR: Color = Color(1, 0.55, 0.45)
const NOTE_COLOR: Color = Color(0.8, 0.82, 0.9)

var _lines: VBoxContainer = VBoxContainer.new()
var _ok: Button = Button.new()
var _cancel: Button = Button.new()
var _action: Callable


func _build_content() -> void:
	_lines.add_theme_constant_override("separation", 3)
	box.add_child(_lines)
	_cancel.text = "CANCEL"
	button_row([_ok, _cancel])
	_ok.pressed.connect(_on_ok)
	_cancel.pressed.connect(hide)


## title_key: 제목 번역 키. items: 들어가는 것(흐린 글자 줄). warnings: 경고(빨강). ok_text: 확인 버튼 글자.
func open(title_key: String, items: PackedStringArray, warnings: PackedStringArray, ok_text: String, action: Callable) -> void:
	title.text = title_key
	_ok.text = ok_text
	_action = action
	for child in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	for line in items:
		_lines.add_child(_label(line, NOTE_COLOR))
	if not items.is_empty() and not warnings.is_empty():
		_lines.add_child(SectionBox.divider())
	for line in warnings:
		_lines.add_child(_label(line, WARN_COLOR))
	show()
	_cancel.grab_focus()


func _label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 10)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 260.0
	return label


func _on_ok() -> void:
	hide()
	if _action.is_valid():
		_action.call()
