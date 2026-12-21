class_name ModalPanel
extends Control
# 책임: 화면을 어둡게 덮고 가운데에 금테 패널을 띄우는 작은 창의 뼈대(구매 확인·조합 결과 등).
# 덮는 동안 뒤 창은 눌리지 않는다. Esc는 닫기만. 자식 클래스는 _build_content()에서 box에 내용을 넣는다.

const PANEL_BG: Color = Color(0.1, 0.1, 0.14)
const PANEL_BORDER: Color = Color(1, 0.86, 0.5)
const TITLE_COLOR: Color = Color(1, 0.86, 0.5)
const DIM: Color = Color(0, 0, 0, 0.6)

## 패널 안 세로 줄(제목 아래). 자식 클래스가 채운다.
var box: VBoxContainer = VBoxContainer.new()
var title: Label = Label.new()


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
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(SectionBox.divider())
	_build_content()
	hide()


func _build_content() -> void:
	pass


## 아래 버튼 줄(가운데 정렬)을 만들어 box에 붙인다.
func button_row(buttons: Array[Button]) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for b in buttons:
		b.custom_minimum_size = Vector2(80, 22)
		row.add_child(b)
	box.add_child(row)
	return row


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hide()
