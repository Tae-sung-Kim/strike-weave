class_name LookBuyDialog
extends Control
# 책임: 외형 창의 구매 확인. 살 외형 목록(이름 · 값)과 합계·남는 재화를 보여 주고 "구매"를 누르면 confirmed.
# 화면 전체를 어둡게 덮어 뒤 창을 누르지 못하게 한다. Esc·취소는 닫기만.

signal confirmed

const PANEL_BG: Color = Color(0.1, 0.1, 0.14)
const PANEL_BORDER: Color = Color(1, 0.86, 0.5)
const TITLE_COLOR: Color = Color(1, 0.86, 0.5)
const PRICE_COLOR: Color = Color(1, 0.86, 0.5)
const DIM: Color = Color(0, 0, 0, 0.6)

var _list: VBoxContainer = VBoxContainer.new()
var _total: Label = Label.new()
var _buy: Button = Button.new()
var _cancel: Button = Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = SectionBox.box_style(PANEL_BG, PANEL_BORDER)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(220, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title: Label = Label.new()
	title.text = "LOOK_BUY_TITLE"  # 키 그대로(자동 번역)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(SectionBox.divider())
	_list.add_theme_constant_override("separation", 2)
	box.add_child(_list)
	box.add_child(SectionBox.divider())
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_total)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_buy.text = "LOOK_BUY_CONFIRM"
	_cancel.text = "CANCEL"
	for b: Button in [_buy, _cancel]:
		b.custom_minimum_size = Vector2(80, 22)
		row.add_child(b)
	_buy.pressed.connect(_on_buy)
	_cancel.pressed.connect(hide)
	hide()


## 살 외형들과 지금 재화로 목록을 채우고 연다. 첫 포커스는 취소(실수로 바로 사지 않게).
func open(items: Array[LookData], currency: int) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var total: int = 0
	for look in items:
		var row: HBoxContainer = HBoxContainer.new()
		var name_label: Label = Label.new()
		name_label.text = tr(look.display_name)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var price: Label = Label.new()
		price.text = NumberFormat.group(look.price)
		price.add_theme_color_override("font_color", PRICE_COLOR)
		row.add_child(name_label)
		row.add_child(price)
		_list.add_child(row)
		total += look.price
	_total.text = tr("LOOK_BUY_TOTAL") % [NumberFormat.group(total), NumberFormat.group(currency - total)]
	_buy.disabled = total > currency
	show()
	_cancel.grab_focus()


func _on_buy() -> void:
	hide()
	confirmed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hide()
