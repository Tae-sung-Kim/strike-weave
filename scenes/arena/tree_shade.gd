class_name TreeShade
extends Node2D
# 책임: 나무 그림자와 회복 표시(초록 테두리, 하트) 그리기. 바닥 층이라 캐릭터보다 아래. 값은 TreeObstacle이 넣는다.

var radius: float = 0.0
var shadow_color: Color
var heal_color: Color
var used: bool = false
var heart_scale: float = 1.0


func _draw() -> void:
	if radius <= 0.0:
		return
	draw_circle(Vector2.ZERO, radius, shadow_color)
	# 이로운 곳 표시: 아직 안 쓴 나무 그림자만 초록 테두리와 하트(쓰면 사라진다).
	if used:
		return
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(heal_color, 0.8), 1.5)
	var c: Color = Color(heal_color, 0.95)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * heart_scale)
	draw_circle(Vector2(-3.5, -2.5), 3.5, c)
	draw_circle(Vector2(3.5, -2.5), 3.5, c)
	draw_colored_polygon(PackedVector2Array([Vector2(-6.9, -1.2), Vector2(6.9, -1.2), Vector2(0, 8)]), c)
