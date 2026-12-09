class_name PuddlePatch
extends Node2D
# 책임: 물웅덩이 하나를 바닥에 그린다(반투명 파란 원 + 물결 테두리). 외부 그림 없음. 느려짐 판정은 HazardField가 한다.

var color: Color = Color(0.25, 0.5, 0.85, 0.35)
var radius: float = 26.0


func setup(data: HazardData) -> void:
	color = data.color
	radius = data.radius
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color, minf(1.0, color.a * 2.5)), 1.5)
	draw_arc(Vector2.ZERO, radius * 0.55, 0.2, PI - 0.2, 16, Color(color, minf(1.0, color.a * 2.0)), 1.0)
