class_name TerrainPatch
extends Node2D
# 책임: 속성 지형 하나를 바닥에 칠한다(반투명 원 + 테두리). 외부 그림 없음. 효과 판정은 TerrainField가 한다.

var color: Color = Color.WHITE
var radius: float = 40.0


func setup(terrain: TerrainData, zone_radius: float) -> void:
	color = terrain.color
	radius = zone_radius
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color, minf(1.0, color.a * 2.5)), 1.5)
