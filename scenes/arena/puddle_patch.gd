class_name PuddlePatch
extends Node2D
# 책임: 물웅덩이 하나를 바닥에 그린다(반투명 파란 원 + 물결 테두리). 외부 그림 없음. 느려짐 판정은 HazardField가 한다.

var color: Color = Color(0.25, 0.5, 0.85, 0.35)
var radius: float = 26.0
var warn_color: Color = Color(0.95, 0.4, 0.3)


func setup(data: HazardData) -> void:
	color = data.color
	radius = data.radius
	warn_color = data.warn_color
	if get_child_count() == 0:
		var label: Label = Label.new()
		label.text = tr("HAZARD_SLOW")
		label.add_theme_font_size_override("font_size", 8)
		label.add_theme_color_override("font_color", warn_color)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("outline_size", 3)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.position = Vector2(-16.0, 1.0)
		add_child(label)
	queue_redraw()


func _draw() -> void:
	# 불이익 표시: 어두운 물 + 붉은 점선 테두리 + 아래 방향 화살표(느려짐). 이로운 곳(초록)·속성 지형(속성 색 원)과 구분된다.
	draw_circle(Vector2.ZERO, radius, color)
	var dashes: int = 14
	for i in dashes:
		var a: float = TAU * i / dashes
		draw_arc(Vector2.ZERO, radius, a, a + TAU / dashes * 0.55, 6, Color(warn_color, 0.9), 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(-9, -12), Vector2(9, -12), Vector2(0, -1)]), Color(warn_color, 0.9))
