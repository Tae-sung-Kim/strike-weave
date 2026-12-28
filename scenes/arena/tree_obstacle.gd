class_name TreeObstacle
extends StaticBody2D
# 책임: 나무 하나(장애물의 한 종류). 충돌 원(줄기) + 도형으로 그린 줄기·잎(그림자와 회복 표시는 TreeShade). setup()으로 크기와 그림자 자리를 정한다.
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
## 잎 가운데의 높이(px). 충돌과는 상관없다.
@export var height: float = 18.0

var _radius: float = 12.0
var _shadow_offset: Vector2 = Vector2.ZERO
var _shadow_radius: float = 0.0
var _wither: float = 0.0
## 회복이 자란 정도(0~1). 하트 크기로 보인다.
var _growth: float = 0.0
var _wither_tween: Tween
var _shade: TreeShade = TreeShade.new()

@onready var shape_node: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_shade.z_index = ArenaDepth.GROUND_Z
	add_child(_shade)


func setup(radius: float, shadow_offset: Vector2 = Vector2.ZERO, shadow_radius: float = 0.0) -> void:
	_radius = radius
	_shadow_offset = shadow_offset
	_shadow_radius = shadow_radius
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape_node.shape = circle
	_shade.position = shadow_offset
	_shade.radius = shadow_radius
	_shade.shadow_color = shadow_color
	_shade.heal_color = heal_color
	_refresh_shade()
	queue_redraw()


## point가 이 나무 그림자 안인가(그림자 반지름이 0이면 항상 false).
func shade_covers(point: Vector2) -> bool:
	return _shadow_radius > 0.0 and point.distance_to(global_position + _shadow_offset) <= _shadow_radius


## 회복이 자란 정도. 눈에 띄게 달라졌을 때만 다시 그린다.
func set_growth(value: float) -> void:
	if absf(value - _growth) >= 0.04 or (value >= 1.0 and _growth < 1.0) or value < _growth:
		_growth = value
		_refresh_shade()


## 회복을 썼다: 잎이 초록에서 회갈색으로 시든다.
func mark_used() -> void:
	used = true
	_refresh_shade()
	if _wither_tween != null and _wither_tween.is_valid():
		_wither_tween.kill()
	_wither_tween = create_tween()
	_wither_tween.tween_method(_set_wither, 0.0, 1.0, wither_time)


func _set_wither(value: float) -> void:
	_wither = value
	queue_redraw()


## 뒤(위쪽)에 선 point의 몸을 잎이 가리는가.
func hides(point: Vector2) -> bool:
	return DepthRules.hides(global_position, _radius + leaf_extra, height, point)


func _refresh_shade() -> void:
	_shade.used = used
	_shade.heart_scale = lerpf(heart_min_scale, heart_max_scale, _growth)
	_shade.queue_redraw()


## 줄기(바닥에서 위로) → 잎 덩어리 → 왼쪽 위 밝은 잎.
func _draw() -> void:
	var leaf: float = _radius + leaf_extra
	var top: Vector2 = Vector2(0, -height)
	var rim: Color = leaf_rim_color.lerp(used_rim_color, _wither)
	var fill: Color = leaf_color.lerp(used_leaf_color, _wither)
	var trunk: float = _radius * 0.4
	draw_circle(Vector2.ZERO, trunk, trunk_color.darkened(0.25))
	draw_rect(Rect2(-trunk, -height, trunk * 2.0, height), trunk_color)
	draw_circle(top, leaf, fill)
	draw_arc(top, leaf, 0.0, TAU, 24, rim, 2.0)
	draw_circle(top + Vector2(-0.28, -0.3) * leaf, leaf * 0.55, fill.lightened(0.12))
