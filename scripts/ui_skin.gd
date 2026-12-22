class_name UiSkin
extends RefCounted
# 책임: 화면 공통 꾸밈. 큰 화면의 뒷배경(ColorRect)을 둥근 금빛 테두리 틀로 바꾼다. 글자·단추 모양은 main_theme.tres가 맡는다.

const FRAME_BORDER: Color = Color(0.55, 0.45, 0.28)


## back의 색을 그대로 쓰는 둥근 틀 Panel을 back 안에 넣는다(back 자체는 투명하게). 이미 했으면 건너뛴다.
static func frame(back: ColorRect, radius: int = 8, border_width: int = 2) -> void:
	if back.has_node("SkinFrame"):
		return
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = back.color
	style.border_color = FRAME_BORDER
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 6
	var panel: Panel = Panel.new()
	panel.name = "SkinFrame"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style)
	back.color = Color(0, 0, 0, 0)
	back.add_child(panel)
	back.move_child(panel, 0)


## 큰 창 제목을 무기·외형·스킬 창과 같은 모양으로: 왼쪽 정렬 금빛 글자 + 바로 아래 구분선.
static func header(title: Label) -> void:
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	var rule: HSeparator = SectionBox.divider()
	title.add_sibling(rule)


## 빈 상태 안내(고를 것이 없거나 아직 기록이 없을 때): 흐린 글자, 가운데, 위에 여백.
static func empty_hint(text: String, font_size: int = 11) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.55, 0.56, 0.66))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.y = 60.0
	return label


## 작은 칩(둥근 바탕 + 글자 한 줄). 능력치·배지에 쓴다.
static func chip(text: String, color: Color, bg: Color, font_size: int) -> PanelContainer:
	var chip_box: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(4)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	chip_box.add_theme_stylebox_override("panel", style)
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	chip_box.add_child(label)
	return chip_box
