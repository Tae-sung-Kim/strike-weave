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

## 윗면의 높이(px)와 옆면이 어두운 정도. 충돌과는 상관없다.
@export var height: float = 14.0
@export var side_darken: float = 0.4

var cracked: bool = false
var broken: bool = false
var _radius: float = 12.0
var _shadow: Polygon2D = Polygon2D.new()

@onready var shape_node: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_shadow.z_index = ArenaDepth.GROUND_Z
	add_child(_shadow)


func setup(radius: float, is_cracked: bool = false) -> void:
	_radius = radius
	cracked = is_cracked
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape_node.shape = circle
	# 횃불이 위쪽 벽에 있어 그림자는 오른쪽 아래로 눕는다(나무 그림자와 같은 방향).
	var points: PackedVector2Array = PackedVector2Array()
	for i in 20:
		points.append(Vector2.from_angle(TAU * i / 20.0) * Vector2(radius * 1.15, radius * 0.95))
	_shadow.polygon = points
	_shadow.position = Vector2(6, 5)
	_shadow.color = shadow_color
	queue_redraw()


## 금 간 기둥이면 부서져 지나갈 수 있게 되고 true. 노드는 남긴다(Arena가 웨이브마다 지운다).
func shatter() -> bool:
	if not cracked or broken:
		return false
	broken = true
	_shadow.hide()
	shape_node.set_deferred("disabled", true)
	Sfx.play(&"slam")
	queue_redraw()
	return true


## 뒤(위쪽)에 선 point의 몸을 가리는가.
func hides(point: Vector2) -> bool:
	return not broken and DepthRules.hides(global_position, _radius, height, point)


## 옆면(아래 둥근 면 + 몸통) → 오른쪽 어두운 면 → 윗면.
func _draw() -> void:
	if broken:
		for i in 7:
			draw_circle(Vector2.from_angle(i * 2.4) * _radius * (0.25 + 0.11 * i), 2.0 + (i % 3), rubble_color)
		return
	var stone: Color = cracked_color if cracked else fill_color
	var side: Color = stone.darkened(side_darken)
	var top: Vector2 = Vector2(0, -height)
	draw_circle(Vector2.ZERO, _radius, side)
	draw_rect(Rect2(-_radius, -height, _radius * 2.0, height), side)
	draw_rect(Rect2(_radius * 0.35, -height, _radius * 0.65, height), side.darkened(0.25))
	draw_circle(top, _radius, stone)
	draw_arc(top, _radius, 0.0, TAU, 24, rim_color, 2.0)
	if cracked:
		for line: PackedVector2Array in [PackedVector2Array([Vector2(-0.8, -0.4), Vector2(-0.2, -0.1), Vector2(0.1, 0.35), Vector2(0.6, 0.7)]), PackedVector2Array([Vector2(0.3, -0.85), Vector2(0.05, -0.45), Vector2(-0.2, -0.1)]), PackedVector2Array([Vector2(0.1, 0.35), Vector2(-0.4, 0.75)])]:
			draw_polyline(Transform2D(0.0, Vector2.ONE * _radius, 0.0, top) * line, crack_color, 1.5)
		# 금이 옆면으로 이어져 앞에서도 보이게.
		draw_polyline(PackedVector2Array([Vector2(0.3 * _radius, _radius * 0.8 - height), Vector2(0.05 * _radius, _radius * 0.8 - height * 0.5), Vector2(0.25 * _radius, _radius * 0.8)]), crack_color, 1.5)
