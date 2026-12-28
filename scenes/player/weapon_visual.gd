class_name WeaponVisual
extends Node
# 책임: 무기 강화 단계별 겉모습. 그림 없이 Polygon2D(칼)·셰이더(빛)·Line2D(궤적)·CPUParticles2D(불꽃)·Tween으로 단계마다 더한다.
# 기본 단계: 1 = 칼날 색, 2 = 빛(셰이더 + 뒤 빛), 3 = 그라데이션 궤적, 4 = 끝 불꽃 + 타격 불꽃, 5 = 금색 + 숨쉬기 + 빠른 빛 + 타격 폭발.
# 타격 이펙트는 SkillCaster가 그린다(hit_* 값을 apply 뒤에 Player가 넘긴다).

## 칼(ShaderMaterial = weapon_glow)과 베기 이펙트. Player 씬에서 연결한다.
@export var blade: Polygon2D
@export var slash_effect: Polygon2D

@export_group("From Level")
@export var color_from: int = 2
@export var glow_from: int = 4
@export var trail_from: int = 6
@export var sparks_from: int = 8
## 금색, 불꽃 두 배, 빛 숨쉬기, 빠른 빛 띠, 타격 폭발.
@export var max_look_from: int = 10
## 12단계: 궤적이 굵어지고 불꽃이 1.5배. 15단계(전설): 불꽃 3배, 뒤 빛이 더 크고 빛 띠가 더 빠르다.
@export var big_from: int = 12
@export var legend_from: int = 15
## 18단계: 칼끝에서 도는 별빛. 20단계: 뒤 빛과 궤적이 무지개색으로 바뀐다.
@export var star_from: int = 18
@export var prism_from: int = 20
@export var star_size: float = 7.0
@export var star_turn_time: float = 2.4
@export var prism_colors: PackedColorArray = PackedColorArray([Color(1, 0.8, 0.3), Color(1, 0.4, 0.7), Color(0.5, 0.6, 1), Color(0.4, 1, 0.8)])
@export var prism_time: float = 0.7
@export var big_trail_scale: float = 1.5
@export var legend_glow_width: float = 3.5
@export var legend_sweep_multiplier: float = 1.5

@export_group("Look")
@export var level_1_color: Color = Color(1.0, 0.6, 0.2)
@export var max_level_color: Color = Color(1.0, 0.85, 0.35)
@export var glow_color: Color = Color(1.0, 0.9, 0.6)
@export var sweep_speed: float = 0.67
## 최대 단계에서 빛 띠 속도 배율.
@export var max_sweep_multiplier: float = 2.0
## 무기 뒤 빛: 무기 윤곽을 이만큼(px) 고르게 넓힌 모양(활처럼 기준점에서 떨어진 모양도 어긋나지 않는다).
@export var back_glow_width: float = 2.2
@export var back_glow_alpha: float = 0.7
## 뒤 빛 색을 칼날 색보다 이만큼 밝게(더하기 블렌드라 어두우면 갈색 테두리처럼 보인다).
@export var back_glow_lighten: float = 0.4
@export var trail_width: float = 3.0
## 궤적 끝 굵기 비율(1 → 이 값으로 가늘어짐).
@export var trail_end_width: float = 0.2
@export var spark_amount: int = 12
@export var spark_lifetime: float = 0.4
@export var spark_speed: float = 18.0
@export var spark_color: Color = Color(1.0, 0.55, 0.15)
@export var pulse_time: float = 0.6
@export var pulse_min_alpha: float = 0.1

@export_group("Hit Effect")
## 단계 sparks_from부터 타격 지점에 무기 색 불꽃을 더한다. 최대 단계는 hit_burst_scene(금색 폭발)도.
@export var hit_spark_scene: PackedScene
@export var hit_burst_scene: PackedScene
@export var hit_burst_size: float = 0.6

## apply 뒤 값(SkillCaster로 넘김). 장면이 null이면 그리지 않는다.
var hit_spark: PackedScene
var hit_burst: PackedScene
var hit_color: Color = Color.WHITE

## 고른 무기 모양 외형(없으면 null). apply 전에 넣는다: 칼날·궤적 색을 tint 쪽으로, fx = "trail"이면 강화 전에도 궤적.
var skin: LookData
## 무기 모양 색을 칼날 색에 섞는 비율.
@export var skin_mix: float = 0.75
var _back_glow: Polygon2D
## 뒤 빛·궤적은 더하기 블렌드(어두운 배경에서 빛나 보이게).
var _additive: CanvasItemMaterial
var _pulse_tween: Tween


## 단계에 맞게 효과를 켠다. 베기 궤적은 SkillEffects가 점을 넣으므로 그 선을 돌려준다(trail_from 미만이면 null).
func apply(level: int) -> Line2D:
	var max_look: bool = level >= max_look_from
	var big: bool = level >= big_from
	var legend: bool = level >= legend_from
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var color: Color = blade.color
	if level >= color_from:
		color = level_1_color
	if max_look:
		color = max_level_color
	if skin != null and skin.tint.a > 0.0:
		color = color.lerp(skin.tint, skin_mix)
	blade.color = color
	var material: ShaderMaterial = blade.material as ShaderMaterial
	if level >= glow_from:
		# 빛 띠가 지나가는 구간을 무기 길이에 맞춘다.
		var span: Rect2 = _bounds(blade.polygon)
		material.set_shader_parameter("blade_start", span.position.x)
		material.set_shader_parameter("blade_end", span.end.x)
		material.set_shader_parameter("glow_amount", 1.0)
		material.set_shader_parameter("glow_color", glow_color)
		material.set_shader_parameter("sweep_speed", sweep_speed * (max_sweep_multiplier if max_look else 1.0) * (legend_sweep_multiplier if legend else 1.0))
		_back_glow = Polygon2D.new()
		_back_glow.polygon = _grown(blade.polygon, legend_glow_width if legend else back_glow_width)
		_back_glow.color = Color(color.lightened(back_glow_lighten), back_glow_alpha)
		_back_glow.show_behind_parent = true
		_back_glow.material = _additive
		blade.add_child(_back_glow)
	var trail: Line2D = null
	if level >= trail_from or (skin != null and skin.fx == &"trail"):
		trail = Line2D.new()
		trail.width = trail_width * (big_trail_scale if big else 1.0)
		var gradient: Gradient = Gradient.new()
		gradient.set_color(0, Color(color, 0.0))
		gradient.set_color(1, Color(color, 1.0))
		if level >= prism_from:
			for i in prism_colors.size():
				gradient.add_point(float(i + 1) / (prism_colors.size() + 1), Color(prism_colors[i], float(i + 1) / (prism_colors.size() + 1)))
		trail.gradient = gradient
		var curve: Curve = Curve.new()
		curve.add_point(Vector2(0.0, trail_end_width))
		curve.add_point(Vector2(1.0, 1.0))
		trail.width_curve = curve
		trail.material = _additive
		slash_effect.add_child(trail)
	if level >= sparks_from:
		var sparks: CPUParticles2D = CPUParticles2D.new()
		sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
		sparks.emission_points = _tips()
		sparks.amount = roundi(spark_amount * (2 if max_look else 1) * (1.5 if big else 1.0) * (2.0 if legend else 1.0))
		sparks.lifetime = spark_lifetime
		sparks.spread = 180.0
		sparks.gravity = Vector2.ZERO
		sparks.initial_velocity_min = spark_speed * 0.5
		sparks.initial_velocity_max = spark_speed
		sparks.color = spark_color
		blade.add_child(sparks)
		hit_spark = hit_spark_scene
		hit_color = color
	if max_look:
		hit_burst = hit_burst_scene
		if _back_glow != null and is_inside_tree():
			_pulse_tween = create_tween().set_loops()
			_pulse_tween.tween_property(_back_glow, "modulate:a", pulse_min_alpha / back_glow_alpha, pulse_time)
			_pulse_tween.tween_property(_back_glow, "modulate:a", 1.0, pulse_time)
	if level >= star_from:
		for at in _tips():
			_add_star(at)
	if level >= prism_from and _back_glow != null:
		_back_glow.color = Color(prism_colors[1], back_glow_alpha)
		if is_inside_tree():
			var prism: Tween = create_tween().set_loops()
			for c in prism_colors:
				prism.tween_property(_back_glow, "color", Color(c, back_glow_alpha), prism_time)
	return trail


static func _bounds(points: PackedVector2Array) -> Rect2:
	var rect: Rect2 = Rect2(points[0], Vector2.ZERO)
	for p in points:
		rect = rect.expand(p)
	return rect


## 윤곽을 width만큼 고르게 넓힌 모양(못 만들면 원래 모양).
static func _grown(points: PackedVector2Array, width: float) -> PackedVector2Array:
	var shapes: Array[PackedVector2Array] = Geometry2D.offset_polygon(points, width, Geometry2D.JOIN_ROUND)
	return shapes[0] if not shapes.is_empty() else points


## 불꽃·별빛 자리: 칼·지팡이는 가장 앞쪽 끝 하나, 활처럼 옆으로 긴 모양은 위아래 두 끝.
func _tips() -> PackedVector2Array:
	var front: Vector2 = blade.polygon[0]
	var top: Vector2 = front
	var bottom: Vector2 = front
	for p in blade.polygon:
		front = p if p.x > front.x else front
		top = p if p.y < top.y else top
		bottom = p if p.y > bottom.y else bottom
	var size: Vector2 = _bounds(blade.polygon).size
	return PackedVector2Array([top, bottom]) if size.y > size.x else PackedVector2Array([front])


## 무기 끝에 네 갈래 별빛을 얹고 천천히 돌린다.
func _add_star(at: Vector2) -> void:
	var star: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for i in 8:
		points.append(Vector2.from_angle(TAU * i / 8.0) * (star_size if i % 2 == 0 else star_size * 0.22))
	star.polygon = points
	star.position = at
	star.color = Color(1, 0.97, 0.85)
	star.material = _additive
	blade.add_child(star)
	if is_inside_tree():
		create_tween().set_loops().tween_property(star, "rotation", TAU, star_turn_time).from(0.0)


func _shifted(points: PackedVector2Array, shift_x: float) -> PackedVector2Array:
	if shift_x == 0.0:
		return points
	var out: PackedVector2Array = points.duplicate()
	for i in out.size():
		out[i].x -= shift_x
	return out

## 무기 모양을 적용한다: 칼날 도형(없으면 씬 기본 칼 유지)과 장식 도형들. 칼날과 같은 부모 아래에 이름 "Accent*"로 붙고, 다시 부르면 이전 장식을 지운다.
func apply_shape(weapon: WeaponData) -> void:
	var hand: Node = blade.get_parent()
	for child in hand.get_children():
		if String(child.name).begins_with("Accent"):
			hand.remove_child(child)
			child.queue_free()
	(hand as Node2D).position = Vector2(weapon.hand_x, 0.0)
	hand.set_meta(&"rest_x", weapon.hand_x)
	hand.set_meta(&"rest_angle", weapon.rest_angle_deg)
	var grip: Node2D = hand.get_node_or_null("Grip") as Node2D
	if grip != null:
		grip.position.x = weapon.grip_x
	if not weapon.blade_polygon.is_empty():
		blade.polygon = _shifted(weapon.blade_polygon, weapon.shape_shift_x)
		blade.color = weapon.blade_color
	for i in weapon.accent_polygons.size():
		var accent: Polygon2D = Polygon2D.new()
		accent.name = "Accent%d" % i
		accent.polygon = _shifted(weapon.accent_polygons[i], weapon.shape_shift_x)
		accent.color = weapon.accent_colors[i] if i < weapon.accent_colors.size() else Color.WHITE
		hand.add_child(accent)
