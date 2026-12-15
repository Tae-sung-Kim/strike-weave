class_name TerrainPatch
extends Node2D
# 책임: 속성 지형 하나를 바닥에 칠한다(반투명 원 + 테두리 + 강해짐/약해짐 속성 표시)와 속성별 움직임(불 = 불티·일렁이는 테두리, 물 = 번지는 물결, 번개 = 튀는 전기). 외부 그림 없음. 효과 판정은 TerrainField가 한다.

const BOOST_COLOR: Color = Color(0.5, 1.0, 0.55)
const PENALTY_COLOR: Color = Color(1.0, 0.45, 0.35)

## 불: 불티 개수·수명·올라가는 속도(px/s), 테두리가 일렁이는 크기(px)와 속도.
@export var ember_amount: int = 16
@export var ember_lifetime: float = 1.1
@export var ember_speed: float = 18.0
@export var flame_wobble: float = 1.6
@export var flame_speed: float = 5.0
## 물: 물결 개수와 한 번 번지는 시간(초), 테두리 출렁임 크기(px).
@export var ripple_count: int = 3
@export var ripple_time: float = 2.4
@export var water_wobble: float = 1.5
## 번개: 전기 줄기 수, 다시 튀는 간격(초), 줄기 길이(반지름 비율).
@export var spark_count: int = 4
@export var spark_interval: float = 0.14
@export var spark_length: float = 0.35
## 독: 올라오는 거품 개수와 한 번 떠올라 터지는 시간(초).
@export var bubble_count: int = 6
@export var bubble_time: float = 1.6
## 바람: 흐르는 줄 개수와 한 번 흘러 나가는 시간(초). 땅: 갈라진 금 개수.
@export var wind_streaks: int = 8
@export var wind_time: float = 1.2
@export var crack_count: int = 6

var color: Color = Color.WHITE
var radius: float = 40.0
var _tag: StringName = &""
var _t: float = 0.0
var _spark_left: float = 0.0
var _sparks: Array[PackedVector2Array] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(terrain: TerrainData, zone_radius: float) -> void:
	color = terrain.color
	radius = zone_radius
	_tag = terrain.tag
	_sparks.clear()
	for child in get_children():
		child.queue_free()
	if _tag == &"fire":
		add_child(_make_embers())
	# 위 줄: ▲ 같은 속성(강해짐), 아래 줄: ▼ 반대 속성(약해짐).
	_add_row(-7.0, terrain.tag, true)
	if terrain.opposite != &"":
		_add_row(7.0, terrain.opposite, false)
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _tag == &"lightning":
		_spark_left -= delta
		if _spark_left <= 0.0:
			_spark_left = spark_interval
			_roll_sparks()
	queue_redraw()


func _add_row(y: float, tag: StringName, boost: bool) -> void:
	var label: Label = Label.new()
	label.text = tr("ELEMENT_" + String(tag).to_upper())
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", BOOST_COLOR if boost else PENALTY_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(-6.0, y - 7.0)
	add_child(label)


## 불티: 지형 안에서 위로 솟으며 사그라드는 더하기 블렌드 입자.
func _make_embers() -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	var add_blend: CanvasItemMaterial = CanvasItemMaterial.new()
	add_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add_blend
	p.amount = ember_amount
	p.lifetime = ember_lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.85
	p.direction = Vector2.UP
	p.spread = 20.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = ember_speed * 0.6
	p.initial_velocity_max = ember_speed
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 0.85, 0.35, 0.9), Color(1, 0.45, 0.1, 0.6), Color(0.7, 0.1, 0.03, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = ramp
	return p


## 전기 줄기: 가운데에서 바깥으로 뻗는 꺾인 선 몇 줄. 일정 간격으로 새로 굴린다(지직거림).
func _roll_sparks() -> void:
	_sparks.clear()
	for i in spark_count:
		var start: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * radius * _rng.randf_range(0.1, 0.75)
		var heading: float = _rng.randf() * TAU
		var pts: PackedVector2Array = [start]
		var pos: Vector2 = start
		for j in 3:
			heading += _rng.randf_range(-1.1, 1.1)
			pos += Vector2.from_angle(heading) * radius * spark_length / 3.0
			if pos.length() > radius * 0.95:
				break
			pts.append(pos)
		_sparks.append(pts)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	var rim: Color = Color(color, minf(1.0, color.a * 2.5))
	match _tag:
		&"fire":
			_draw_rim(rim, flame_wobble, flame_speed, 7.0)
			# 안쪽 따뜻한 빛이 깜빡인다.
			draw_circle(Vector2.ZERO, radius * 0.6, Color(1, 0.55, 0.15, 0.05 + 0.03 * sin(_t * 7.0)))
		&"poison":
			_draw_rim(rim, 1.2, 3.0, 5.0)
			for i in bubble_count:
				var life: float = fposmod(_t / bubble_time + float(i) / bubble_count * 1.7, 1.0)
				var ang: float = float(i) * 2.399 + floorf(_t / bubble_time + float(i) / bubble_count * 1.7) * 1.3
				var spot: Vector2 = Vector2.from_angle(ang) * radius * (0.25 + 0.55 * fposmod(float(i) * 0.37, 1.0))
				draw_arc(spot + Vector2(0, -life * 4.0), 1.0 + life * 2.2, 0.0, TAU, 10, Color(0.65, 1.0, 0.3, 0.7 * (1.0 - life)), 1.0)
		&"water":
			_draw_rim(rim, water_wobble, 2.0, 2.0)
			for i in ripple_count:
				var phase: float = fposmod(_t / ripple_time + float(i) / ripple_count, 1.0)
				draw_arc(Vector2.ZERO, radius * phase, 0.0, TAU, 32, Color(color.r + 0.2, color.g + 0.2, color.b + 0.1, 0.5 * (1.0 - phase)), 1.0)
		&"wind":
			_draw_rim(rim, 0.8, 2.5, 3.0)
			# 바람: 가운데에서 바깥으로 흐르는 짧은 줄(밀어내는 방향을 보여 준다).
			for i in wind_streaks:
				var life: float = fposmod(_t / wind_time + float(i) / wind_streaks, 1.0)
				var dir: Vector2 = Vector2.from_angle(float(i) * TAU / wind_streaks + 0.4 * sin(_t * 0.7))
				var from: Vector2 = dir * radius * (0.15 + 0.7 * life)
				draw_line(from, from + dir * radius * 0.16, Color(0.8, 1.0, 0.9, 0.7 * (1.0 - life)), 1.0)
		&"earth":
			_draw_rim(rim, 0.5, 14.0, 5.0)
			# 땅: 갈라진 금(고정)이 떨리듯 어른거린다.
			var shake: float = 0.4 * sin(_t * 18.0)
			for k in crack_count:
				var base: float = float(k) * TAU / crack_count + 0.3
				var p1: Vector2 = Vector2.from_angle(base) * radius * 0.12
				var p2: Vector2 = Vector2.from_angle(base + 0.35) * radius * 0.45
				var p3: Vector2 = Vector2.from_angle(base - 0.25) * radius * 0.8
				draw_polyline(PackedVector2Array([p1, p2 + Vector2(shake, 0), p3]), Color(0.25, 0.14, 0.06, 0.8), 1.0)
		&"lightning":
			_draw_rim(rim, 0.6, 9.0, 9.0)
			for pts in _sparks:
				if pts.size() > 1:
					draw_polyline(pts, Color(1, 1, 0.75, 0.9), 1.0)
					draw_polyline(pts, Color(1, 0.9, 0.3, 0.35), 3.0)
		_:
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, rim, 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -4), Vector2(-8, -4), Vector2(-11, -10)]), BOOST_COLOR)
	if get_child_count() > 1:
		draw_colored_polygon(PackedVector2Array([Vector2(-14, 4), Vector2(-8, 4), Vector2(-11, 10)]), PENALTY_COLOR)


## 테두리: 반지름이 각도마다 sin으로 일렁인다(amp px, 속도 speed, 물결 개수 waves).
func _draw_rim(rim: Color, amp: float, speed: float, waves: float) -> void:
	var pts: PackedVector2Array = []
	var steps: int = 40
	for i in steps + 1:
		var a: float = TAU * i / steps
		pts.append(Vector2.from_angle(a) * (radius + amp * sin(a * waves + _t * speed)))
	draw_polyline(pts, rim, 1.5)
