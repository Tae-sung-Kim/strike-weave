class_name MenuTopBar
extends Panel
# 메인 화면 오른쪽 위 보조 버튼 줄. 반투명 막대 하나에 납작한 버튼을 얹고,
# 정보(가이드·업적·기록)와 시스템(설정·종료)을 구분선으로 나눈다. 종료는 흐린 붉은 글자로 덜 눈에 띄게.

@export var font_size: int = 10
@export var button_gap: float = 2.0
## 정보 묶음과 시스템 묶음 사이 간격(가운데에 구분선).
@export var group_gap: float = 10.0
@export var pad: float = 3.0
@export var min_width: float = 40.0
@export var text_pad: float = 12.0
@export var text_color: Color = Color(0.85, 0.86, 0.92)
@export var quit_color: Color = Color(0.9, 0.55, 0.5)
@export var focus_color: Color = Color(1.0, 0.85, 0.45)

var _divider: ColorRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.11, 0.72)
	style.border_color = Color(0.55, 0.45, 0.28, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", style)
	_divider = ColorRect.new()
	_divider.color = Color(0.55, 0.45, 0.28, 0.6)
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_divider)


## 버튼에 납작한 모양을 입힌다(한 번). quit은 마지막 버튼.
func style_buttons(buttons: Array[Button]) -> void:
	for b in buttons:
		b.add_theme_font_size_override("font_size", font_size)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var s: StyleBoxFlat = StyleBoxFlat.new()
			s.set_corner_radius_all(4)
			s.content_margin_left = 4.0
			s.content_margin_right = 4.0
			s.bg_color = {"hover": Color(1, 1, 1, 0.1), "pressed": Color(0, 0, 0, 0.3)}.get(state, Color(0, 0, 0, 0))
			if state == "focus":
				s.draw_center = false
				s.border_color = focus_color
				s.set_border_width_all(1)
			b.add_theme_stylebox_override(state, s)
		var color: Color = quit_color if b == buttons[-1] else text_color
		b.add_theme_color_override("font_color", color)
		b.add_theme_color_override("font_focus_color", color.lightened(0.25))
		b.add_theme_color_override("font_hover_color", color.lightened(0.25))
		b.add_theme_color_override("font_pressed_color", color.darkened(0.2))


## 오른쪽 끝(right, 부모 기준 x)에 붙여 늘어놓는다. split 번째 버튼부터 시스템 묶음.
func arrange(buttons: Array[Button], right: float, split: int) -> void:
	var x: float = right - pad
	var divider_x: float = 0.0
	var top: float = buttons[0].offset_top
	var height: float = buttons[0].offset_bottom - top
	for i in range(buttons.size() - 1, -1, -1):
		var w: float = maxf(buttons[i].get_combined_minimum_size().x + text_pad, min_width)
		buttons[i].offset_right = x
		buttons[i].offset_left = x - w
		x -= w
		if i == split:
			x -= group_gap
			divider_x = x + group_gap / 2.0
		elif i > 0:
			x -= button_gap
	position = Vector2(x - pad, top - pad)
	size = Vector2(right - x + pad, height + pad * 2.0)
	_divider.position = Vector2(divider_x - position.x, pad + 4.0)
	_divider.size = Vector2(1.0, height - 8.0)
