class_name StatusMarks
extends Node2D
# 책임: 적 상태 효과 표시(출혈 빨간 원, 빙결 하늘색 원·서리 가루, 화상 불꽃, 감전 번개 줄기)와 몸 색. 그림만, 상태는 Enemy의 StatusTracker.

## 상태 중 몸 색(self_modulate)을 바꾸고 공중에 띄울 대상(Visual/Body). Enemy 씬에서 연결한다.
@export var body: Node2D
## 공중 상태 때 몸이 뜨는 높이(px)와 올라가는/떨어지는 시간(초).
@export var lift_height: float = 30.0
## 공중일 때 바닥 그림자(좁아지고 옅어져 "떴다"가 보이게. 원점 아래에 있어 가로만 줄임)와 그 가로 배율·투명도, 몸이 뒤집히듯 도는 각도(도).
@export var shadow: Node2D
@export var lift_shadow_scale: float = 0.55
@export var lift_shadow_alpha: float = 0.5
@export var lift_tumble_deg: float = 25.0
@export var lift_rise_time: float = 0.18
## 오르기·떨어지기가 공중 시간에서 차지할 수 있는 최대 비율(짧은 공중이면 줄어듦).
@export var lift_rise_max_ratio: float = 0.33
## 남은 시간이 예상보다 이만큼(초) 넘게 늘었을 때만 다시 띄운 것으로 본다.
@export var lift_retrigger_margin: float = 0.05
@export var bleed_color: Color = Color(1.0, 0.25, 0.25, 0.9)
@export var poison_color: Color = Color(0.55, 0.85, 0.25, 0.9)
@export var poison_body_tint: Color = Color(0.75, 1.0, 0.6)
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
## 빙결 서리 가루(속도 px/s, 양, 수명, 색. 색을 비우면 흰색 → 하늘색).
@export var frost_speed: float = 10.0
@export var frost_amount: int = 12
@export var frost_lifetime: float = 0.8
@export var frost_colors: Gradient
## 감전 중 몸 색과 번개 줄기 수(감전이 가장 앞: 감전 > 빙결 > 화상).
@export var shock_body_tint: Color = Color(1.0, 1.0, 0.6)
@export var shock_arc_count: int = 3
@export var radius: float = 9.0
## 둘 다 걸렸을 때 두 번째 원 반지름 차이.
@export var ring_gap: float = 3.0
@export var ring_width: float = 1.0
@export var points: int = 16
## 발밑(원점 기준 아래).
@export var foot_offset: Vector2 = Vector2(0, 6)

var _bleed: Line2D
var _poison: Line2D
var _chill: Line2D
var _flames: CPUParticles2D
var _frost: CPUParticles2D
var _arcs: LightningArcs
var _lift_tween: Tween
## 지금 띄우기 Tween을 만들 때의 남은 시간(다시 띄웠는지 비교용).
var _lift_for: float = 0.0
var _lift_start_ms: int = 0


func _ready() -> void:
	_bleed = _make_ring(bleed_color, radius)
	_poison = _make_ring(poison_color, radius + ring_gap * 2.0)
	_chill = _make_ring(chill_color, radius + ring_gap)
	_flames = _make_flames()
	_frost = _make_frost()
	_arcs = _make_arcs()
	show_state(null, 1.0)


## status = 적의 상태(null이면 모두 끔). size = 적 크기 배율(큰 적은 표시도 크게).
func show_state(status: StatusTracker, size: float) -> void:
	scale = Vector2.ONE * size
	var chilled: bool = status != null and status.has(StatusEffect.Kind.CHILL)
	var burning: bool = status != null and status.has(StatusEffect.Kind.BURN)
	var shocked: bool = status != null and status.has(StatusEffect.Kind.SHOCK)
	_lift(status.time_left(StatusEffect.Kind.AIRBORNE) if status != null else 0.0)
	_bleed.visible = status != null and status.has(StatusEffect.Kind.BLEED)
	var poisoned: bool = status != null and status.has(StatusEffect.Kind.POISON)
	_poison.visible = poisoned
	_chill.visible = chilled
	_flames.emitting = burning
	_frost.emitting = chilled
	if shocked and not _arcs.visible:
		_arcs.restart()
	elif not shocked:
		_arcs.stop()
	var tint: Color = burn_body_tint if burning else Color.WHITE
	tint = poison_body_tint if poisoned and not burning else tint
	tint = chill_body_tint if chilled else tint
	body.self_modulate = shock_body_tint if shocked else tint


## 공중: 남은 시간(air_left) 동안 몸을 띄웠다가 떨어뜨린다(그림자·발밑 원은 바닥에). 0이면 끊는다.
## 다시 띄우면(남은 시간이 늘면) 새로 시작, 다른 효과 만료로 다시 불리면 이어 간다. Enemy는 경직 중 걷기 흔들림을 멈춰 이 높이를 덮어쓰지 않는다.
func _lift(air_left: float) -> void:
	if air_left <= 0.0:
		_kill_lift()
		return
	# 같은 공중(다른 효과가 끝나 다시 불림)이면 이어 간다. 남은 시간이 늘었을 때(다시 띄움)만 새로 시작.
	var elapsed: float = (Time.get_ticks_msec() - _lift_start_ms) / 1000.0
	if _lift_for > 0.0 and air_left <= _lift_for - elapsed + lift_retrigger_margin:
		return
	_kill_lift()
	_lift_for = air_left
	_lift_start_ms = Time.get_ticks_msec()
	var rise: float = minf(lift_rise_time, air_left * lift_rise_max_ratio)
	_lift_tween = create_tween()
	_lift_tween.tween_property(body, "position:y", -lift_height, rise).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lift_tween.parallel().tween_property(body, "rotation", deg_to_rad(lift_tumble_deg), rise)
	_lift_tween.parallel().tween_property(shadow, "scale:x", lift_shadow_scale, rise)
	_lift_tween.parallel().tween_property(shadow, "modulate:a", lift_shadow_alpha, rise)
	_lift_tween.tween_interval(air_left - rise * 2.0)
	_lift_tween.tween_property(body, "position:y", 0.0, rise).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_lift_tween.parallel().tween_property(body, "rotation", 0.0, rise)
	_lift_tween.parallel().tween_property(shadow, "scale:x", 1.0, rise)
	_lift_tween.parallel().tween_property(shadow, "modulate:a", 1.0, rise)


func _kill_lift() -> void:
	_lift_for = 0.0
	if _lift_tween != null and _lift_tween.is_valid():
		_lift_tween.kill()
	body.position.y = 0.0
	body.rotation = 0.0
	shadow.scale = Vector2.ONE
	shadow.modulate.a = 1.0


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
	var ramp: Gradient = burn_flame_colors
	if ramp == null:
		ramp = _gradient([Color(1, 0.75, 0.3, 0.7), Color(1, 0.4, 0.08, 0.6), Color(0.7, 0.08, 0.03, 0)])
	var p: CPUParticles2D = _make_aura(burn_flame_amount, burn_flame_lifetime, burn_flame_speed, burn_flame_scale_min, burn_flame_scale_max, ramp)
	p.spread = 15.0
	p.gravity = Vector2.ZERO
	return p


## 몸 둘레에 반짝이며 내려앉는 서리 가루(흰색 → 하늘색).
func _make_frost() -> CPUParticles2D:
	var ramp: Gradient = frost_colors
	if ramp == null:
		ramp = _gradient([Color(1, 1, 1, 0.9), Color(0.6, 0.88, 1, 0.6), Color(0.4, 0.7, 1, 0)])
	var p: CPUParticles2D = _make_aura(frost_amount, frost_lifetime, frost_speed, 1.5, 2.5, ramp)
	p.spread = 60.0
	p.gravity = Vector2(0, frost_speed * 2.0)
	return p


## 감전: 몸에서 튀는 번개 줄기(보이는 동안 계속 지직거림).
func _make_arcs() -> LightningArcs:
	var arcs: LightningArcs = LightningArcs.new()
	arcs.arc_count = shock_arc_count
	arcs.length = radius * 1.4
	arcs.start_radius = radius * 0.5
	arcs.position = Vector2(0, -radius * 0.3)
	add_child(arcs)
	arcs.stop()
	return arcs


## 몸 둘레에서 위로 뿜는 더하기 블렌드 파티클(화상·빙결 공용). 퍼짐·중력은 부르는 쪽이 정한다.
func _make_aura(amount: int, lifetime: float, speed: float, scale_min: float, scale_max: float, ramp: Gradient) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.emitting = false
	# 더하기 블렌드: 겹치면 더 밝게 빛난다.
	var add_blend: CanvasItemMaterial = CanvasItemMaterial.new()
	add_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add_blend
	p.amount = amount
	p.lifetime = lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.7
	p.direction = Vector2.UP
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = shrink
	p.color_ramp = ramp
	p.position = Vector2(0, -radius * 0.3)
	add_child(p)
	return p


func _gradient(colors: Array[Color]) -> Gradient:
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray(colors)
	return g
