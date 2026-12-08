class_name Pillar
extends StaticBody2D
# 책임: 기둥 하나(돌 장애물). 충돌 원 + 도형으로 그린 겉모습(외부 그림 없음). setup()으로 크기를 정한다.

@export var fill_color: Color = Color(0.32, 0.34, 0.42)
@export var rim_color: Color = Color(0.55, 0.58, 0.7)
@export var shadow_color: Color = Color(0, 0, 0, 0.35)

var _radius: float = 12.0

@onready var shape_node: CollisionShape2D = $CollisionShape2D


func setup(radius: float) -> void:
	_radius = radius
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape_node.shape = circle
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(2, 3), _radius, shadow_color)
	draw_circle(Vector2.ZERO, _radius, fill_color)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 24, rim_color, 2.0)
