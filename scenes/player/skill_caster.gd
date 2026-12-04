class_name SkillCaster
extends Node2D
# 책임: 평타·스킬 실행(판정, 대미지는 DamageCalc, 콤보는 SkillCombo), 돌진 베기 미끄러짐, 회전 베기, 막기, 베기·막기 이펙트.
# Player의 자식(원점 = 플레이어 위치). 입력·이동·쿨타임은 Player가 한다. 돌진 속도는 update()로 돌려준다.

# shortcut: 한 번에 32마리까지만 맞는다. 웨이브에서 적이 빽빽해지면 늘리거나 @export로 올린다.
const MAX_HITS: int = 32

## 베기 이펙트(부채꼴)와 그 부모(조준 방향으로 도는 WeaponPivot). Player 씬에서 연결한다.
@export var slash_effect: Polygon2D
@export var pivot: Node2D

@export_group("Slash Effect")
## 베기 부채꼴의 반각(도).
@export var slash_half_angle_deg: float = 30.0
## 휘두르는 각도(도). -값에서 +값으로 돈다.
@export var swing_angle_deg: float = 45.0
@export var slash_segments: int = 8
## 휘두르는 시간 = motion_time × 이 비율. 나머지 시간은 사라지기만 한다.
@export var swing_time_ratio: float = 0.5
@export var spin_segments: int = 24

@export_group("Explosion Effect")
@export var explosion_time: float = 0.2
@export var explosion_start_scale: float = 0.5
@export var explosion_segments: int = 16

@export_group("Guard Effect")
@export var guard_radius: float = 14.0
@export var guard_width: float = 2.0
@export var guard_color: Color = Color(0.6, 0.85, 1.0, 0.9)
@export var guard_flash_color: Color = Color(1, 1, 1, 1)
@export var guard_flash_time: float = 0.1

## Player가 _ready에서 넣어 준다. damage = 강화 단계가 반영된 무기 대미지.
var weapon: WeaponData
var damage: int = 0
## 베기 궤적(무기 강화 3단계부터). 없으면 그리지 않는다.
var trail: Line2D
## 원거리 스킬 투사체를 꺼낼 풀. Arena가 넣어 준다.
var projectiles: ProjectilePool
var combo_table: ComboTable
var hit_mask: int = 2

var _slash_tween: Tween
var _guard_tween: Tween
var _explosion_tween: Tween
## 원거리 폭발 번쩍임(하나를 다시 씀). 월드 좌표에 그린다.
var _explosion: Polygon2D
var _hit_shape: CircleShape2D = CircleShape2D.new()
var _hit_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _guard: Line2D
var _dash_skill: SkillData
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_left: float = 0.0
var _block_skill: SkillData
var _block_left: float = 0.0


func _ready() -> void:
	_hit_query.shape = _hit_shape
	slash_effect.visible = false
	_guard = Line2D.new()
	_guard.width = guard_width
	_guard.default_color = guard_color
	_guard.hide()
	pivot.add_child(_guard)
	_explosion = Polygon2D.new()
	_explosion.top_level = true
	_explosion.hide()
	add_child(_explosion)


## 스킬(평타 포함)을 쓴다. aim = 조준 각도. 모션 시간(초)을 돌려준다.
func use(skill: SkillData, aim: float) -> float:
	_hit_query.collision_mask = hit_mask
	match skill.action:
		SkillData.Action.DASH_STRIKE:
			_dash_skill = skill
			_dash_dir = Vector2.from_angle(aim)
			_dash_left = skill.dash_time
			return skill.dash_time + skill.motion_time
		SkillData.Action.SPIN:
			_strike(skill, Vector2.ZERO)
			_play_spin(skill)
		SkillData.Action.BLOCK:
			_block_skill = skill
			_block_left = skill.block_time
			_show_guard(skill)
			return skill.block_time
		_:
			if skill.range_type == SkillData.RangeType.RANGED:
				_shoot(skill, aim)
			else:
				_strike(skill, Vector2.from_angle(aim) * skill.area)
			_play_slash(skill)
	return skill.motion_time


## 매 물리 프레임. 돌진 중이면 미끄러질 속도를, 아니면 ZERO를 돌려준다. 돌진이 끝나는 프레임에 앞을 벤다.
func update(delta: float, aim: float) -> Vector2:
	if _block_left > 0.0:
		_block_left -= delta
		if _block_left <= 0.0:
			_end_block()
	if _dash_left <= 0.0:
		return Vector2.ZERO
	_dash_left -= delta
	if _dash_left <= 0.0:
		_strike(_dash_skill, Vector2.from_angle(aim) * _dash_skill.area)
		_play_slash(_dash_skill)
		return Vector2.ZERO
	return _dash_dir * (_dash_skill.dash_distance / _dash_skill.dash_time)


func is_dashing() -> bool:
	return _dash_left > 0.0


## 막는 중이고 from(월드 위치)이 커서 쪽 반원 안이면 막는다. aim = 지금 조준 각도.
func try_block(from: Vector2, aim: float) -> bool:
	if _block_left <= 0.0:
		return false
	var to_attacker: Vector2 = from - global_position
	var half: float = deg_to_rad(_block_skill.block_arc_deg) / 2.0
	if to_attacker != Vector2.ZERO and absf(angle_difference(aim, to_attacker.angle())) > half:
		return false
	_flash_guard()
	return true


## 회피 등으로 진행 중인 돌진·막기·이펙트를 끊는다.
func cancel() -> void:
	_dash_left = 0.0
	_end_block()
	_kill(_slash_tween)
	slash_effect.hide()


## 원거리: 같은 베기 모션에 투사체만 날린다. 맞히면 근접과 같은 _hit_enemy(넉백은 맞은 위치 기준).
func _shoot(skill: SkillData, aim: float) -> void:
	if projectiles == null or skill.projectile_scene == null or skill.projectile_speed <= 0.0:
		return
	var lifetime: float = skill.projectile_range / skill.projectile_speed
	var on_hit: Callable = func(enemy: Enemy, at: Vector2) -> void: _on_projectile_hit(enemy, skill, at)
	projectiles.acquire(skill.projectile_scene).launch_skill(global_position, Vector2.from_angle(aim), skill.projectile_speed, lifetime, skill.pierce_count, skill.effect_color, on_hit)


## 투사체가 맞았다. 폭발이 있으면 맞은 자리 원 안 모두(맞은 적 포함), 없으면 맞은 적만.
func _on_projectile_hit(enemy: Enemy, skill: SkillData, at: Vector2) -> void:
	if skill.explode_radius <= 0.0:
		_hit_enemy(enemy, skill, at)
		return
	_strike(skill, at - global_position, skill.explode_radius, at)
	_play_explosion(skill, at)


## 원 하나(중심 = 내 위치 + offset, 반지름 = radius, 기본 area) 안의 적을 모두 맞힌다. from = 넉백 기준점(기본 내 위치).
func _strike(skill: SkillData, offset: Vector2, radius: float = -1.0, from: Vector2 = Vector2.INF) -> void:
	_hit_query.collision_mask = hit_mask
	_hit_shape.radius = radius if radius > 0.0 else skill.area
	_hit_query.transform = Transform2D(0.0, global_position + offset)
	for hit in get_world_2d().direct_space_state.intersect_shape(_hit_query, MAX_HITS):
		var enemy: Enemy = hit["collider"] as Enemy
		if enemy != null:
			_hit_enemy(enemy, skill, from)


## 적 하나에 스킬을 맞힌다(근접·원거리 공용). from = 넉백 기준점(기본: 내 위치). 배율 = 순서(그 적의 마지막 스킬) × 상황(그 적의 지금 상태) × 속성 상성. 평타는 콤보와 무관.
func _hit_enemy(enemy: Enemy, skill: SkillData, from: Vector2 = Vector2.INF) -> void:
	if from == Vector2.INF:
		from = global_position
	var multiplier: float = 1.0
	if not skill.tags.is_empty():
		# shortcut: 실제 경과 시간이라 일시정지 중에도 흐른다. 일시정지가 생기면 게임 시간 기준으로 바꾼다.
		var now: float = Time.get_ticks_msec() / 1000.0
		var sequence: float = SkillCombo.sequence_multiplier(enemy.last_skill_tags, skill.tags, now - enemy.last_skill_time, combo_table)
		var situation: float = SkillCombo.situation_multiplier(enemy.situation_tags(now, combo_table.chain_time), skill.tags, combo_table)
		var affinity: float = SkillCombo.affinity_multiplier(skill.tags, enemy.data.element, combo_table)
		multiplier = SkillCombo.final_multiplier(sequence * situation, affinity, combo_table)
		enemy.remember_skill(skill.tags, now)
	# 끊기는 배율 계산(예고중) 뒤에 한다.
	if skill.interrupts:
		enemy.interrupt_attack()
	var amount: int = DamageCalc.calculate(damage, skill.damage_multiplier, multiplier)
	enemy.take_damage(amount, from.direction_to(enemy.global_position) * skill.knockback, multiplier)


func _play_slash(skill: SkillData) -> void:
	var swing: float = deg_to_rad(swing_angle_deg)
	_start_effect(skill, _make_fan(skill.area * 2.0, deg_to_rad(slash_half_angle_deg), slash_segments), -swing)
	_slash_tween.tween_property(slash_effect, "rotation", swing, skill.motion_time * swing_time_ratio)
	_slash_tween.parallel().tween_property(slash_effect, "modulate:a", 0.0, skill.motion_time)
	_slash_tween.tween_callback(slash_effect.hide)


## 회전 베기: 내 주변 원이 한 바퀴 돌며 사라진다(pivot 회전을 상쇄하지 않아도 원이라 같아 보인다).
func _play_spin(skill: SkillData) -> void:
	_start_effect(skill, _make_fan(skill.area, PI, spin_segments), 0.0)
	_slash_tween.tween_property(slash_effect, "rotation", TAU, skill.motion_time * swing_time_ratio)
	_slash_tween.parallel().tween_property(slash_effect, "modulate:a", 0.0, skill.motion_time)
	_slash_tween.tween_callback(slash_effect.hide)


func _play_explosion(skill: SkillData, at: Vector2) -> void:
	_kill(_explosion_tween)
	_explosion.polygon = _make_fan(skill.explode_radius, PI, explosion_segments)
	_explosion.color = skill.effect_color
	_explosion.global_position = at
	_explosion.scale = Vector2.ONE * explosion_start_scale
	_explosion.modulate.a = 1.0
	_explosion.show()
	_explosion_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_explosion_tween.tween_property(_explosion, "scale", Vector2.ONE, explosion_time)
	_explosion_tween.parallel().tween_property(_explosion, "modulate:a", 0.0, explosion_time)
	_explosion_tween.tween_callback(_explosion.hide)


func _start_effect(skill: SkillData, polygon: PackedVector2Array, start_rotation: float) -> void:
	_kill(_slash_tween)
	slash_effect.polygon = polygon
	if trail != null:
		# 부채꼴의 바깥 호(가운데 점 제외)를 따라 그린다.
		trail.points = polygon.slice(1)
	slash_effect.color = skill.effect_color
	slash_effect.visible = true
	slash_effect.rotation = start_rotation
	slash_effect.modulate.a = 1.0
	_slash_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _make_fan(radius: float, half_angle: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = [Vector2.ZERO]
	for i in segments + 1:
		var a: float = lerpf(-half_angle, half_angle, float(i) / segments)
		points.append(Vector2.from_angle(a) * radius)
	return points


## 앞쪽 호(block_arc_deg)를 보여 준다. pivot과 함께 커서 쪽으로 돈다.
func _show_guard(skill: SkillData) -> void:
	var half: float = deg_to_rad(skill.block_arc_deg) / 2.0
	var points: PackedVector2Array = []
	for i in slash_segments + 1:
		points.append(Vector2.from_angle(lerpf(-half, half, float(i) / slash_segments)) * guard_radius)
	_guard.points = points
	_guard.default_color = guard_color
	_guard.show()


func _flash_guard() -> void:
	_kill(_guard_tween)
	_guard.default_color = guard_flash_color
	_guard_tween = create_tween()
	_guard_tween.tween_property(_guard, "default_color", guard_color, guard_flash_time)


func _end_block() -> void:
	_block_left = 0.0
	_kill(_guard_tween)
	_guard.hide()


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
