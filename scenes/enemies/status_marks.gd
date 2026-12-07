class_name StatusMarks
extends Node2D
# 책임: 적 상태 효과 표시(출혈 빨간 원, 빙결 하늘색 원, 화상 몸에서 피어오르는 불꽃)와 몸 색. 그림만, 상태는 Enemy의 StatusTracker.

## 빙결·화상 중 몸(Body.self_modulate) 색. Enemy 씬에서 연결한다.
@export var body: CanvasItem
@export var bleed_color: Color = Color(1.0, 0.25, 0.25, 0.9)
@export var chill_color: Color = Color(0.5, 0.85, 1.0, 0.9)
@export var chill_body_tint: Color = Color(0.7, 0.85, 1.0)
## 화상 중 몸 색(빙결이 같이 걸리면 빙결 색).
@export var burn_body_tint: Color = Color(1.0, 0.75, 0.55)
## 화상 불꽃이 위로 솟는 속도(px/s)와 양.
@export var burn_flame_speed: float = 42.0
@export var burn_flame_amount: int = 22
@export var burn_flame_lifetime: float = 0.6
@export var burn_flame_scale_min: float = 3.5
@export var burn_flame_scale_max: float = 6.0
## 불꽃 색(수명 동안). 비우면 노랑 → 주황 → 빨강.
@export var burn_flame_colors: Gradient
@export var radius: float = 9.0
## 둘 다 걸렸을 때 두 번째 원 반지름 차이.
@export var ring_gap: float = 3.0
@export var ring_width: float = 1.0
@export var points: int = 16
## 발밑(원점 기준 아래).
@export var foot_offset: Vector2 = Vector2(0, 6)

var _bleed: Line2D
var _chill: Line2D
var _flames: CPUParticles2D


func _ready() -> void:
	_bleed = _make_ring(bleed_color, radius)
	_chill = _make_ring(chill_color, radius + ring_gap)
	_flames = _make_flames()
	show_state(null, 1.0)


## status = 적의 상태(null이면 모두 끔). size = 적 크기 배율(큰 적은 표시도 크게).
func show_state(status: StatusTracker, size: float) -> void:
	scale = Vector2.ONE * size
	var chilled: bool = status != null and status.has(StatusEffect.Kind.CHILL)
	var burning: bool = status != null and status.has(StatusEffect.Kind.BURN)
	_bleed.visible = status != null and status.has(StatusEffect.Kind.BLEED)
	_chill.visible = chilled
	_flames.emitting = burning
	body.self_modulate = chill_body_tint if chilled else (burn_body_tint if burning else Color.WHITE)


func _make_ring(color: Color, r: float) -> Line2D:
	var ring: Line2D = Line2D.new()
	ring.width = ring_width
	ring.default_color = color
	ring.closed = true
	var pts: PackedVector2Array = []
	for i in points:
		# 납작한 타원(바닥에 깔린 느낌).
		var v: Vector2 = Vector2.from_angle(TAU * i / points) * r
		pts.append(Vector2(v.x, v.y * 0.4) + foot_offset)
	ring.points = pts
	add_child(ring)
	return ring


## 몸 둘레에서 위로 솟는 불꽃(노랑 → 주황 → 빨강, 작아지며 사라짐).
func _make_flames() -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.emitting = false
	# 더하기 블렌드: 불꽃끼리 겹치면 더 밝게 빛난다.
	var add_blend: CanvasItemMaterial = CanvasItemMaterial.new()
	add_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add_blend
	p.amount = burn_flame_amount
	p.lifetime = burn_flame_lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.7
	p.direction = Vector2.UP
	p.spread = 15.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = burn_flame_speed * 0.6
	p.initial_velocity_max = burn_flame_speed
	p.scale_amount_min = burn_flame_scale_min
	p.scale_amount_max = burn_flame_scale_max
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = shrink
	var ramp: Gradient = burn_flame_colors
	if ramp == null:
		ramp = Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		ramp.colors = PackedColorArray([Color(1, 0.75, 0.3, 0.7), Color(1, 0.4, 0.08, 0.6), Color(0.7, 0.08, 0.03, 0)])
	p.color_ramp = ramp
	p.position = Vector2(0, -radius * 0.3)
	add_child(p)
	return p
