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
