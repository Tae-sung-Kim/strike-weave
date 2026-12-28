class_name TreeObstacle
extends StaticBody2D
# 책임: 나무 하나(장애물의 한 종류). 충돌 원(줄기) + 도형으로 그린 줄기·잎·그림자. setup()으로 크기와 그림자 자리를 정한다.
# 그림자 안의 빗나감 판정은 ShadowField가 한다(여기는 그리기만).

@export var trunk_color: Color = Color(0.4, 0.28, 0.18)
@export var leaf_color: Color = Color(0.2, 0.4, 0.26)
@export var leaf_rim_color: Color = Color(0.12, 0.26, 0.17)
@export var shadow_color: Color = Color(0, 0, 0, 0.5)
## 그림자 밑 회복을 쓴 뒤 시든 잎 색(초록이 빠진 회갈색)과 시드는 시간(초).
@export var used_leaf_color: Color = Color(0.42, 0.4, 0.34)
@export var used_rim_color: Color = Color(0.28, 0.26, 0.22)
@export var wither_time: float = 0.6
## 아직 안 쓴 회복 그림자 테두리 색.
@export var heal_color: Color = Color(0.45, 1.0, 0.5)
## 하트 크기: 방 시작 때와 다 자랐을 때.
@export var heart_min_scale: float = 0.55
@export var heart_max_scale: float = 1.3

## 그림자 회복을 이미 썼는가.
var used: bool = false
## 잎이 충돌 원보다 이만큼(px) 더 크다.
@export var leaf_extra: float = 4.0

var _radius: float = 12.0
var _shadow_offset: Vector2 = Vector2.ZERO
var _shadow_radius: float = 0.0
var _wither: float = 0.0
## 회복이 자란 정도(0~1). 하트 크기로 보인다.
var _growth: float = 0.0
var _wither_tween: Tween

@onready var shape_node: CollisionShape2D = $CollisionShape2D


func setup(radius: float, shadow_offset: Vector2 = Vector2.ZERO, shadow_radius: float = 0.0) -> void:
	_radius = radius
	_shadow_offset = shadow_offset
	_shadow_radius = shadow_radius
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape_node.shape = circle
	queue_redraw()


## point가 이 나무 그림자 안인가(그림자 반지름이 0이면 항상 false).
func shade_covers(point: Vector2) -> bool:
	return _shadow_radius > 0.0 and point.distance_to(global_position + _shadow_offset) <= _shadow_radius


## 회복이 자란 정도. 눈에 띄게 달라졌을 때만 다시 그린다.
func set_growth(value: float) -> void:
	if absf(value - _growth) >= 0.04 or (value >= 1.0 and _growth < 1.0) or value < _growth:
		_growth = value
		queue_redraw()


## 회복을 썼다: 잎이 초록에서 회갈색으로 시든다.
func mark_used() -> void:
	used = true
	if _wither_tween != null and _wither_tween.is_valid():
		_wither_tween.kill()
	_wither_tween = create_tween()
	_wither_tween.tween_method(_set_wither, 0.0, 1.0, wither_time)


func _set_wither(value: float) -> void:
	_wither = value
	queue_redraw()


func _draw() -> void:
	if _shadow_radius > 0.0:
		draw_circle(_shadow_offset, _shadow_radius, shadow_color)
		# 이로운 곳 표시: 아직 안 쓴 나무 그림자는 초록 테두리(쓰면 시들며 사라진다).
		if not used:
			draw_arc(_shadow_offset, _shadow_radius, 0.0, TAU, 24, Color(heal_color, 0.8), 1.5)
	var leaf: float = _radius + leaf_extra
	draw_circle(Vector2.ZERO, _radius * 0.45, trunk_color)
	draw_circle(Vector2(0, -2), leaf, leaf_color.lerp(used_leaf_color, _wither))
	draw_arc(Vector2(0, -2), leaf, 0.0, TAU, 24, leaf_rim_color.lerp(used_rim_color, _wither), 2.0)
	# 하트는 잎 위에 그려서 가려지지 않게 한다.
	if _shadow_radius > 0.0 and not used:
		_draw_heart(_shadow_offset)


## 이로운 곳 아이콘 ♥(회복). 원 둘 + 삼각형으로 그린다. 그림자 가운데에 놓는다.
func _draw_heart(at: Vector2) -> void:
	var c: Color = Color(heal_color, 0.95)
	draw_set_transform(at, 0.0, Vector2.ONE * lerpf(heart_min_scale, heart_max_scale, _growth))
	at = Vector2.ZERO
	draw_circle(at + Vector2(-3.5, -2.5), 3.5, c)
	draw_circle(at + Vector2(3.5, -2.5), 3.5, c)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-6.9, -1.2), at + Vector2(6.9, -1.2), at + Vector2(0, 8)]), c)
