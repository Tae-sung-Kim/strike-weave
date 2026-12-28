class_name SkillEffects
extends Node2D
# 책임: 스킬 그림만(베기 부채꼴, 회전 원, 폭발·내려찍기 번쩍임, 무기 들어 올리기, 막기 호). 판정·대미지는 SkillCaster.
# Player의 자식. 무기 쪽 그림은 WeaponPivot(조준 방향으로 돎) 아래에 그린다. 칼은 WeaponPivot/Hand 아래라 Hand만 돌려 휘두른다.

## 한 바퀴짜리 모양의 반각. 딱 PI면 첫 점과 끝 점이 겹쳐 Polygon2D가 면을 못 그린다.
const FULL_HALF_ANGLE: float = PI * 0.9998

## 베기 이펙트(부채꼴)와 그 부모(조준 방향으로 도는 WeaponPivot). Player 씬에서 연결한다.
@export var slash_effect: Polygon2D
@export var pivot: Node2D
## 칼을 쥔 손(WeaponPivot의 자식). 평소엔 rest 각도, 공격 때 휘두르기·찌르기·회전·들어올리기.
@export var hand: Node2D

@export_group("Hand Motion")
## 평소 칼 각도(조준 방향 기준, 도). 옆으로 내려 든 자세.
@export var rest_angle_deg: float = 70.0
## 휘두를 때 칼이 도는 반각(도). 칠 때마다 방향이 바뀐다.
@export var hand_swing_deg: float = 80.0
## 평소 손(칼 쥔 곳)의 위치: 몸 가장자리. 회전은 몸 중심을 도니 칼이 얼굴 위가 아니라 몸 옆에서 나온다.
@export var hand_rest: Vector2 = Vector2(4.0, 0.0)
## 센 공격 선딜 젖힘 각도(도).
@export var windup_back_deg: float = 25.0
@export var thrust_back: float = 4.0
@export var thrust_reach: float = 9.0
## 내려찍기 들어 올린 각도(도, 머리 위 뒤쪽).
@export var raise_angle_deg: float = -130.0
## 막기 자세 각도(도, 앞을 가로막음).
@export var guard_angle_deg: float = -90.0
## 모션이 끝나고 평소 자세로 돌아가는 시간.
@export var return_time: float = 0.12

@export_group("Slash Effect")
## 베기 부채꼴의 반각(도).
@export var slash_half_angle_deg: float = 30.0
## 휘두르는 각도(도). -값에서 +값으로 돈다.
@export var swing_angle_deg: float = 45.0
@export var slash_segments: int = 8
## 휘두르는 시간 = motion_time × 이 비율. 나머지 시간은 사라지기만 한다.
@export var swing_time_ratio: float = 0.5
@export var spin_segments: int = 24
## 회전 베기 면의 투명도 배율.
@export_range(0.0, 1.0) var spin_fill_alpha: float = 0.25
## 빛 번짐: 부채꼴 위에 더하기 블렌드로, 가운데 투명 → 날 끝(호)으로 갈수록 밝게.
@export_range(0.0, 1.0) var glow_alpha: float = 0.6
## 빛 색 = 스킬 색을 이만큼 밝게.
@export_range(0.0, 1.0) var glow_lighten: float = 0.3
## 날 끝 호: 가는 흰 선 + 넓고 흐린 빛 선(번짐).
@export var edge_width: float = 2.0
@export var edge_color: Color = Color(1, 1, 1, 0.95)
@export var halo_width: float = 7.0
## 합성 무기 전용 스킬의 베기: 빛 띠·가장자리 선을 이 배수로 굵게(눈에 띄는 고유 모양).
@export var exclusive_line_scale: float = 1.8
## 합성 무기 전용 베기 모양: 부채꼴 꼭짓점을 호 쪽으로 당겨(0 = 일반 부채꼴, 1 = 호 한가운데) 초승달처럼 만들고, 각도를 더 넓힌다.
@export_range(0.0, 0.9, 0.05) var exclusive_apex: float = 0.7
@export var exclusive_half_angle_deg: float = 48.0
## 합성 무기 전용 회전 베기: 바깥 호가 이 개수의 뾰족한 날로 물결치고(깊이 0~1), 날 사이는 안쪽으로 파인다.
@export var exclusive_spin_blades: int = 4
@export_range(0.0, 0.8, 0.05) var exclusive_spin_depth: float = 0.45
@export var exclusive_spin_segments: int = 64
@export_range(0.0, 1.0) var halo_alpha: float = 0.35
## 재질(불꽃 등) 부채꼴은 판정보다 이만큼 크게 그린다(불길이 판정 밖으로 치솟게). 판정은 그대로.
@export var material_draw_scale: float = 1.4
## 조합 속성에서 위에 겹치는 두 번째 속성 그림의 크기 비율(밑그림이 바깥에 드러나게 조금 작게).
@export_range(0.5, 1.0) var mix_scale: float = 0.82
## 재질 베기가 사라지기 시작하는 때(motion_time 비율). 그 전까지는 또렷하다.
@export_range(0.0, 0.95) var material_fade_from: float = 0.5

@export_group("Combo Power")
## 콤보 강화 단계마다 그림이 밝아지는 양, 그 밝기의 이 비율만큼 그림도 커진다(판정 범위는 그대로).
@export var power_per_level: float = 0.35
@export_range(0.0, 1.0) var power_size_ratio: float = 0.3
## 바닥 자국 크기(타격 반지름 비율).
@export var mark_scale: float = 0.75
## 무기 강화 단계별 속성 이펙트의 양.
@export var element_fx: ElementFx = preload("res://data/element_fx.tres")

@export_group("Explosion Effect")
@export var explosion_time: float = 0.2
@export var explosion_start_scale: float = 0.5
@export var explosion_segments: int = 16
## 폭발 원의 처음 진하기(적과 공격 예고가 비쳐 보이게).
@export_range(0.0, 1.0) var explosion_alpha: float = 0.5

@export_group("Slam Effect")
## 내려찍기 들어 올릴 때 무기(pivot) 크기.
@export var slam_raise_scale: float = 1.4

@export_group("Guard Effect")
@export var guard_radius: float = 14.0
@export var guard_width: float = 2.0
@export var guard_color: Color = Color(0.6, 0.85, 1.0, 0.9)
@export var guard_flash_color: Color = Color(1, 1, 1, 1)
@export var guard_flash_time: float = 0.1

## 베기 궤적(무기 강화 3단계부터). Player가 넣어 준다. 없으면 그리지 않는다.
var trail: Line2D
## 지금 스킬의 연출 세기(1 = 기본). SkillCaster가 쓸 때마다 콤보 강화 단계로 정한다.
var power: float = 1.0
## 무기 강화 단계. Player가 넣어 준다.
var weapon_level: int = 0

var _slash_tween: Tween
## 셰이더 progress(얼음이 깨지는 정도).
var _shape_tween: Tween
var _guard_tween: Tween
var _explosion_tween: Tween
var _raise_tween: Tween
var _hand_tween: Tween
## 휘두르는 방향(1 / -1). 칠 때마다 바뀐다.
var _side: float = 1.0
## 폭발·내려찍기 번쩍임(하나를 다시 씀). 월드 좌표에 그린다.
var _explosion: Polygon2D
var _guard: Line2D
## 베기 부채꼴의 자식이라 회전·사라짐을 같이 따른다.
var _glow: Polygon2D
## 조합 속성의 두 번째 속성 그림.
var _mix: Polygon2D
var _halo: Line2D
var _edge: Line2D
## swing_particles 씬 → 만들어 둔 파티클(부채꼴 자식).
var _swing_fx: Dictionary = {}


func _ready() -> void:
	slash_effect.visible = false
	var add_blend: CanvasItemMaterial = CanvasItemMaterial.new()
	add_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = Polygon2D.new()
	_glow.material = add_blend
	slash_effect.add_child(_glow)
	_mix = Polygon2D.new()
	slash_effect.add_child(_mix)
	_halo = Line2D.new()
	_halo.width = halo_width
	_halo.material = add_blend
	slash_effect.add_child(_halo)
	_edge = Line2D.new()
	_edge.width = edge_width
	_edge.default_color = edge_color
	_edge.material = add_blend
	slash_effect.add_child(_edge)
	_guard = Line2D.new()
	_guard.width = guard_width
	_guard.default_color = guard_color
	_guard.hide()
	pivot.add_child(_guard)
	_explosion = Polygon2D.new()
	_explosion.top_level = true
	# top_level은 부모의 층을 물려받지 않는다. 적·기둥(z 1) 위에 보이게.
	_explosion.z_index = 2
	_explosion.hide()
	add_child(_explosion)
	_rest()


func play_slash(skill: SkillData, area_mult: float = 1.0) -> void:
	_side = -_side
	var swing: float = deg_to_rad(swing_angle_deg) * _side
	var excl: bool = skill.is_exclusive()
	_start_effect(skill, _make_fan(skill.area * area_mult * 2.0, deg_to_rad(skill.slash_half_angle_deg if skill.slash_half_angle_deg > 0.0 else (exclusive_half_angle_deg if excl else slash_half_angle_deg)), slash_segments, skill.slash_apex if skill.slash_apex >= 0.0 else (exclusive_apex if excl else 0.0)), -swing)
	_slash_tween.tween_property(slash_effect, "rotation", swing, skill.motion_time * swing_time_ratio)
	if skill.motion == SkillData.Motion.THRUST:
		_thrust(skill.motion_time)
	else:
		var arc: float = deg_to_rad(hand_swing_deg) * _side
		_hand_motion(-arc, arc, skill.motion_time, skill.windup_time if skill.hit_strength != SkillData.HitStrength.LIGHT else 0.0)
	_slash_tween.parallel().tween_property(slash_effect, "modulate:a", 0.0, skill.motion_time)
	_slash_tween.tween_callback(slash_effect.hide)


## 회전 베기: 내 주변 원이 한 바퀴 돌며 사라진다(pivot 회전을 상쇄하지 않아도 원이라 같아 보인다).
func play_spin(skill: SkillData, area_mult: float = 1.0) -> void:
	_start_effect(skill, _make_blades(skill.area * area_mult, skill.spin_blades if skill.spin_blades > 1 else exclusive_spin_blades, exclusive_spin_depth, exclusive_spin_segments) if skill.is_exclusive() or skill.spin_blades > 1 else _make_fan(skill.area * area_mult, PI, spin_segments), 0.0)
	_slash_tween.tween_property(slash_effect, "rotation", TAU, skill.motion_time * swing_time_ratio)
	_hand_motion(0.0, TAU, skill.motion_time)
	_slash_tween.parallel().tween_property(slash_effect, "modulate:a", 0.0, skill.motion_time)
	_slash_tween.tween_callback(slash_effect.hide)


## at(월드)에 반지름 radius 원이 커지며 사라진다.
func play_explosion(color: Color, at: Vector2, radius: float) -> void:
	_kill(_explosion_tween)
	_explosion.polygon = _make_fan(radius, PI, explosion_segments)
	_explosion.color = color
	_explosion.global_position = at
	_explosion.scale = Vector2.ONE * explosion_start_scale
	_explosion.modulate.a = explosion_alpha
	_explosion.show()
	_explosion_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_explosion_tween.tween_property(_explosion, "scale", Vector2.ONE, explosion_time)
	_explosion_tween.parallel().tween_property(_explosion, "modulate:a", 0.0, explosion_time)
	_explosion_tween.tween_callback(_explosion.hide)


## 내려찍기 준비: time 동안 무기를 키운다.
func raise_weapon(time: float) -> void:
	_kill(_raise_tween)
	_raise_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_raise_tween.tween_property(pivot, "scale", Vector2.ONE * slam_raise_scale, time)
	_kill(_hand_tween)
	_hand_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hand_tween.tween_property(hand, "rotation", deg_to_rad(raise_angle_deg), time)


func lower_weapon() -> void:
	_kill(_raise_tween)
	pivot.scale = Vector2.ONE
	# 머리 위에서 앞으로 내리친 뒤 평소 자세로.
	_hand_motion(hand.rotation, 0.0, return_time * 2.0)


## 앞쪽 호(block_arc_deg)를 보여 준다. pivot과 함께 커서 쪽으로 돈다.
func show_guard(skill: SkillData) -> void:
	var half: float = deg_to_rad(skill.block_arc_deg) / 2.0
	var points: PackedVector2Array = []
	for i in slash_segments + 1:
		points.append(Vector2.from_angle(lerpf(-half, half, float(i) / slash_segments)) * guard_radius)
	_guard.points = points
	_guard.default_color = guard_color
	_guard.show()
	_kill(_hand_tween)
	_hand_tween = create_tween()
	_hand_tween.tween_property(hand, "rotation", deg_to_rad(guard_angle_deg), return_time)


func flash_guard() -> void:
	_kill(_guard_tween)
	_guard.default_color = guard_flash_color
	_guard_tween = create_tween()
	_guard_tween.tween_property(_guard, "default_color", guard_color, guard_flash_time)


func hide_guard() -> void:
	_kill(_guard_tween)
	_guard.hide()
	_to_rest()


## 회피·사망: 베기 그림과 들어 올린 무기를 되돌린다(폭발 번쩍임은 그대로 사라지게 둔다).
func cancel() -> void:
	_kill(_raise_tween)
	pivot.scale = Vector2.ONE
	hide_guard()
	_rest()
	_kill(_slash_tween)
	_kill(_shape_tween)
	slash_effect.hide()


## 속성 이펙트에 쓸 단계("스킬 연출 줄이기"면 상한이 있다).
func fx_level() -> int:
	return mini(weapon_level, element_fx.reduced_max_level) if SaveManager.get_setting("less_skill_fx") else weapon_level


func _start_effect(skill: SkillData, polygon: PackedVector2Array, start_rotation: float) -> void:
	_kill(_slash_tween)
	_kill(_shape_tween)
	slash_effect.polygon = polygon
	if trail != null:
		# 부채꼴의 바깥 호(가운데 점 제외)를 따라 그린다.
		trail.points = polygon.slice(1)
	slash_effect.color = skill.color()
	if polygon.size() > 2 and absf(polygon[1].angle_to(polygon[-1])) < 0.1:
		# 한 바퀴 도는 회전은 면이 넓어 적을 가리지 않게 옅게 칠한다(빛나는 테두리가 주인공).
		slash_effect.color.a *= spin_fill_alpha
	var looks: Array[Resource] = []
	if skill.element != null:
		looks = skill.element.looks()
	var mat: Material = looks[0].slash_material if not looks.is_empty() else null
	slash_effect.material = mat
	_mix.visible = looks.size() > 1
	if _mix.visible:
		_mix.polygon = polygon
		_mix.scale = Vector2.ONE * mix_scale
		_mix.material = looks[1].slash_material
	var alpha: float = element_fx.slash_alpha[element_fx.tier(fx_level())]
	var shaders: Array[ShaderMaterial] = []
	for look: ElementData in looks:
		if look.slash_material is ShaderMaterial:
			shaders.append(look.slash_material)
	# 재질(불꽃 등)이 있으면 그 모양이 주인공: 단색용 빛 층·호 선은 끈다.
	_glow.visible = mat == null
	_halo.visible = _glow.visible
	_edge.visible = _glow.visible
	for shader in shaders:
		# 셰이더가 위치를 반지름 1로 맞추는 값(Polygon2D는 텍스처 없이는 UV를 안 넘긴다).
		shader.set_shader_parameter("radius", polygon[1].length())
		shader.set_shader_parameter("half_angle", absf(polygon[1].angle()) if not is_zero_approx(polygon[1].angle()) else PI)
		shader.set_shader_parameter("intensity", power)
		shader.set_shader_parameter("opacity", alpha)
	_glow.polygon = polygon
	# 가운데(첫 점)는 투명, 바깥 호로 갈수록 밝게: 넓은 면이 뿌옇지 않고 날 끝이 빛나 보인다.
	var rim: Color = Color(skill.color().lightened(glow_lighten), glow_alpha)
	var colors: PackedColorArray = []
	colors.resize(polygon.size())
	colors.fill(rim)
	colors[0] = Color(rim, 0.0)
	_glow.vertex_colors = colors
	_halo.points = polygon.slice(1)
	_halo.default_color = Color(rim, halo_alpha)
	_edge.points = _halo.points
	var line_scale: float = exclusive_line_scale if skill.is_exclusive() else 1.0
	_halo.width = halo_width * line_scale
	_edge.width = edge_width * line_scale
	slash_effect.scale = Vector2.ONE * (material_draw_scale if mat != null else 1.0) * (1.0 + (power - 1.0) * power_size_ratio)
	for look: ElementData in looks:
		if look.swing_particles != null:
			_play_swing_particles(look.swing_particles, _halo.points, Color(1, 1, 1, alpha))
	if not looks.is_empty() and fx_level() >= element_fx.shards_from:
		# 짧은 베기와 함께 흐려지거나 숨지 않게 조준 축에 단다.
		_play_swing_particles(element_fx.shards, _halo.points, skill.color(), pivot)
	slash_effect.visible = true
	slash_effect.rotation = start_rotation
	slash_effect.modulate.a = 1.0
	_slash_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not shaders.is_empty():
		# 얼음처럼 시간에 따라 모양이 바뀌는 셰이더용(안 쓰는 셰이더는 무시한다).
		_shape_tween = create_tween()
		_shape_tween.tween_method(func(t: float) -> void:
			for shader in shaders:
				shader.set_shader_parameter("progress", t)
				shader.set_shader_parameter("opacity", alpha * (1.0 - smoothstep(material_fade_from, 1.0, t))), 0.0, 1.0, skill.motion_time)


## 부채꼴 호(arc)의 점마다 바깥쪽으로 파티클을 뿜는다. 씬마다 하나 만들어 parent(기본은 부채꼴) 자식으로 두고 다시 쓴다.
func _play_swing_particles(scene: PackedScene, arc: PackedVector2Array, tint: Color, parent: Node2D = slash_effect) -> void:
	var p: CPUParticles2D = _swing_fx.get(scene)
	if p == null:
		p = scene.instantiate()
		_swing_fx[scene] = p
		parent.add_child(p)
	if parent != slash_effect:
		p.scale = slash_effect.scale
	var normals: PackedVector2Array = []
	for v in arc:
		normals.append(v.normalized())
	p.modulate = tint
	p.emission_points = arc
	p.emission_normals = normals
	p.restart()


## apex: 첫 점(가운데)을 호 쪽으로 radius × apex만큼 당긴다(초승달 모양).
func _make_fan(radius: float, half_angle: float, segments: int, apex: float = 0.0) -> PackedVector2Array:
	half_angle = minf(half_angle, FULL_HALF_ANGLE)
	var points: PackedVector2Array = [Vector2(radius * apex, 0.0)]
	for i in segments + 1:
		var a: float = lerpf(-half_angle, half_angle, float(i) / segments)
		points.append(Vector2.from_angle(a) * radius)
	return points



## 지금 무기를 평소에 든 각도(라디안). WeaponVisual.apply_shape가 무기마다 정한다.
func _rest_angle() -> float:
	return deg_to_rad(float(hand.get_meta(&"rest_angle", rest_angle_deg)))

## 지금 무기의 손 평소 위치(WeaponVisual.apply_shape가 무기마다 정한다. 없으면 hand_rest).
func _rest_pos() -> Vector2:
	return Vector2(float(hand.get_meta(&"rest_x", hand_rest.x)), 0.0)

## 칼을 from → to 각도로 휘두르고(motion_time × swing_time_ratio), 남은 시간 뒤 평소 자세로.
func _hand_motion(from: float, to: float, motion_time: float, windup: float = 0.0) -> void:
	_kill(_hand_tween)
	hand.position = _rest_pos()
	hand.rotation = from
	_hand_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if windup > 0.0:
		# 선딜 젖힘: 휘두르는 반대쪽으로 잠깐 더 당겼다가 휘두른다.
		hand.rotation = from - signf(to - from) * deg_to_rad(windup_back_deg)
		_hand_tween.tween_property(hand, "rotation", from, windup)
	_hand_tween.tween_property(hand, "rotation", to, motion_time * swing_time_ratio)
	_hand_tween.tween_interval(motion_time * (1.0 - swing_time_ratio))
	_hand_tween.tween_callback(_to_rest)


## 찌르기: 칼을 조준 방향으로 두고 뒤로 당겼다가 앞으로 쭉.
func _thrust(motion_time: float) -> void:
	_kill(_hand_tween)
	hand.rotation = 0.0
	hand.position = _rest_pos()
	var step: float = motion_time * swing_time_ratio / 2.0
	_hand_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	_hand_tween.tween_property(hand, "position:x", _rest_pos().x - thrust_back, step).set_ease(Tween.EASE_IN)
	_hand_tween.tween_property(hand, "position:x", _rest_pos().x + thrust_reach, step).set_ease(Tween.EASE_OUT)
	_hand_tween.tween_interval(motion_time * (1.0 - swing_time_ratio))
	_hand_tween.tween_callback(_to_rest)


## 평소 자세로 부드럽게 돌아간다.
func _to_rest() -> void:
	_kill(_hand_tween)
	# 회전 베기 뒤(TAU)에 거꾸로 한 바퀴 되감지 않게 -PI~PI로 맞춘다.
	hand.rotation = wrapf(hand.rotation, -PI, PI)
	_hand_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hand_tween.tween_property(hand, "rotation", _rest_angle(), return_time)
	_hand_tween.parallel().tween_property(hand, "position", Vector2.ZERO, return_time)


## 바로 평소 자세(시작·취소).
func _rest() -> void:
	_kill(_hand_tween)
	hand.rotation = _rest_angle()
	hand.position = _rest_pos()


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


## 바퀴 모양 날: 가운데 점 + 바깥 호가 blades개의 뾰족한 날로 물결친다(날 끝 = radius, 날 사이 = radius × (1 - depth)).
func _make_blades(radius: float, blades: int, depth: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = [Vector2.ZERO]
	for i in segments + 1:
		var a: float = FULL_HALF_ANGLE * 2.0 * float(i) / segments
		var tip: float = pow(0.5 + 0.5 * cos(a * blades), 2.0)
		points.append(Vector2.from_angle(a) * radius * (1.0 - depth * (1.0 - tip)))
	return points
