class_name Pillar
extends StaticBody2D
# 책임: 기둥 하나(돌 장애물). 충돌 원 + 도형으로 그린 겉모습(외부 그림 없음). setup()으로 크기를 정한다. 금 간 기둥은 적이 박으면 부서진다.

@export var fill_color: Color = Color(0.32, 0.34, 0.42)
@export var rim_color: Color = Color(0.55, 0.58, 0.7)
@export var shadow_color: Color = Color(0, 0, 0, 0.35)
## 금 간 기둥의 돌 색과 금 색, 부서지고 남은 돌 조각 색.
@export var cracked_color: Color = Color(0.45, 0.4, 0.36)
@export var crack_color: Color = Color(0.1, 0.09, 0.1, 0.9)
@export var rubble_color: Color = Color(0.3, 0.28, 0.27, 0.8)

var cracked: bool = false
var broken: bool = false
var _radius: float = 12.0

@onready var shape_node: CollisionShape2D = $CollisionShape2D


func setup(radius: float, is_cracked: bool = false) -> void:
	_radius = radius
	cracked = is_cracked
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape_node.shape = circle
	queue_redraw()


## 금 간 기둥이면 부서져 지나갈 수 있게 되고 true. 노드는 남긴다(Arena가 웨이브마다 지운다).
func shatter() -> bool:
	if not cracked or broken:
		return false
	broken = true
	shape_node.set_deferred("disabled", true)
	Sfx.play(&"slam")
	queue_redraw()
	return true


func _draw() -> void:
	if broken:
		for i in 7:
			draw_circle(Vector2.from_angle(i * 2.4) * _radius * (0.25 + 0.11 * i), 2.0 + (i % 3), rubble_color)
		return
	draw_circle(Vector2(2, 3), _radius, shadow_color)
	draw_circle(Vector2.ZERO, _radius, cracked_color if cracked else fill_color)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 24, rim_color, 2.0)
	if cracked:
		for line: PackedVector2Array in [PackedVector2Array([Vector2(-0.8, -0.4), Vector2(-0.2, -0.1), Vector2(0.1, 0.35), Vector2(0.6, 0.7)]), PackedVector2Array([Vector2(0.3, -0.85), Vector2(0.05, -0.45), Vector2(-0.2, -0.1)]), PackedVector2Array([Vector2(0.1, 0.35), Vector2(-0.4, 0.75)])]:
			draw_polyline(Transform2D().scaled(Vector2.ONE * _radius) * line, crack_color, 1.5)
