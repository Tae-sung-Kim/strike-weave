class_name SkillCaster
extends Node2D
# 책임: 평타·스킬 실행(판정, 대미지는 DamageCalc, 콤보는 SkillCombo), 돌진 베기 미끄러짐, 내려찍기 지연, 막기 판정.
# 그림은 SkillEffects가 그린다.
# Player의 자식(원점 = 플레이어 위치). 입력·이동·쿨타임은 Player가 한다. 돌진 속도는 update()로 돌려준다.

# shortcut: 한 번에 32마리까지만 맞는다. 웨이브에서 적이 빽빽해지면 늘리거나 @export로 올린다.
const MAX_HITS: int = 32
## 콤보 강화로 늘어난 투사체 사이 각도(도).
const FAN_STEP_DEG: float = 10.0
## 근접 연타 사이 간격(초).
const REPEAT_INTERVAL: float = 0.08

## 도약 시작. Player가 몸·칼을 time 동안 height만큼 포물선으로 띄운다(그림자는 바닥).
signal leap_started(time: float, height: float)

## 스킬 그림. Player 씬에서 연결한다.
@export var effects: SkillEffects

## Player가 _ready에서 넣어 준다. damage = 강화 단계가 반영된 무기 대미지.
var weapon: WeaponData
var damage: int = 0
## 원거리 스킬 투사체를 꺼낼 풀. Arena가 넣어 준다.
var projectiles: ProjectilePool
## 타격 이펙트 풀(Arena가 넣어 줌)과 무기 강화 단계별 타격 이펙트(Player가 WeaponVisual 값으로 넣어 줌). 장면이 null이면 없음.
var effect_pool: EffectPool
## 속성 지형(불·물·번개 바닥). Arena가 넣는다. 비어 있으면 지형 효과 없음.
var terrain: TerrainField
var hit_spark: PackedScene
var hit_burst: PackedScene
var hit_burst_size: float = 1.0
var hit_color: Color = Color.WHITE
var combo_table: ComboTable
## 무기 강화 단계 보너스(WeaponBonus). Player가 판 시작 때 채운다.
var bonus_chain_time: float = 0.0
var bonus_trait: float = 0.0
var bonus_focus_max: float = 0.0
var hit_mask: int = 2
## RAIN 낙하 지점: 커서 월드 좌표(Player가 매 프레임 넣음). 영역·방 모양 판정은 rain(SkillRain)에 Arena가 넣는다.
var aim_point: Vector2 = Vector2.ZERO
## 낙하·빛 고리 표시(_ready에서 만든다).
var rain: SkillRain
## 장애물 물리 레이어. 타격 중심에서 적까지 이 레이어가 가로막으면 맞지 않는다.
const OBSTACLE_MASK: int = 32

var _hit_shape: CircleShape2D = CircleShape2D.new()
var _hit_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _sight_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.new()
var _dash_skill: SkillData
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_left: float = 0.0
var _block_skill: SkillData
var _slam_skill: SkillData
var _slam_dir: Vector2 = Vector2.RIGHT
var _slam_left: float = 0.0
var _block_left: float = 0.0
## 집중: 마지막으로 맞힌 적과 그 적에게 쌓인 횟수, 마지막으로 맞힌 시각.
var _focus_enemy: Enemy
var _focus_spawn_id: int = 0
var _focus_count: int = 0
var _focus_time: float = 0.0
## 집중으로 맞힌 적이 그 타격에 죽었다: 다음 적은 새로 시작하지 않고 쌓인 집중을 이어 받는다(한 번).
var _focus_carry: bool = false
## 콤보 연속과 지금 쓴 스킬의 강화 효과(use에서 정함, 맞는 순간 _hit_enemy·_strike가 씀). 낙하처럼 늦게 맞는 것은 _rain_impact가 자기 값으로 잠깐 바꿔 끼운다.
var _chain: ComboChain = ComboChain.new()
var _boost_level: int = 0
var _area_mult: float = 1.0
var _damage_mult: float = 1.0
var _boost_heavy: bool = false
## 같은 스킬이 더 나가는 개수(공통 규칙, 0 = 한 번). 근접은 연타로 _repeat_*가 이어서 친다. 연타 중 맞은 타격은 순서 콤보 계산에서 뺀다(_follow_up).
var _extra: int = 0
var _repeat_skill: SkillData
var _repeat_left: int = 0
var _repeat_timer: float = 0.0
var _follow_up: bool = false


func _ready() -> void:
	_hit_query.shape = _hit_shape
	_sight_query.collision_mask = OBSTACLE_MASK
	rain = SkillRain.new()
	add_child(rain)


## 스킬(평타 포함)을 쓴다. aim = 조준 각도. 모션 시간(초)을 돌려준다.
func use(skill: SkillData, aim: float) -> float:
	_hit_query.collision_mask = hit_mask
	_repeat_left = 0
	_begin_boost(skill)
	# 내려찍기·도약은 내려칠 때·착지할 때 낸다.
	if skill.action != SkillData.Action.SLAM and skill.action != SkillData.Action.LEAP:
		Sfx.play(skill.cast_sfx)
	match skill.action:
		SkillData.Action.DASH_STRIKE, SkillData.Action.LEAP:
			_dash_skill = skill
			_dash_dir = Vector2.from_angle(aim)
			_dash_left = skill.dash_time
			if skill.action == SkillData.Action.LEAP:
				leap_started.emit(skill.dash_time, skill.jump_height)
			return skill.dash_time + skill.motion_time
		SkillData.Action.SPIN:
			_strike(skill, Vector2.ZERO)
			effects.play_spin(skill)
			_start_repeat(skill)
		SkillData.Action.RAIN:
			_cast_rain(skill)
		SkillData.Action.SLAM:
			_slam_skill = skill
			_slam_dir = Vector2.from_angle(aim)
			_slam_left = skill.hit_delay
			if skill.hit_delay <= 0.0:
				_do_slam()
				return skill.motion_time
			effects.raise_weapon(skill.hit_delay)
			return skill.hit_delay + skill.motion_time
		SkillData.Action.BLOCK:
			_block_skill = skill
			_block_left = skill.block_time
			effects.show_guard(skill)
			return skill.block_time
		_:
			if skill.range_type == SkillData.RangeType.RANGED:
				_shoot(skill, aim)
			else:
				_strike(skill, Vector2.from_angle(aim) * skill.area)
			effects.play_slash(skill, _area_mult)
			_start_repeat(skill)
	return skill.motion_time + _repeat_left * REPEAT_INTERVAL


## 매 물리 프레임. 돌진 중이면 미끄러질 속도를, 아니면 ZERO를 돌려준다. 돌진이 끝나는 프레임에 앞을 벤다.
func update(delta: float, aim: float) -> Vector2:
	if _repeat_left > 0:
		_repeat_timer -= delta
		if _repeat_timer <= 0.0:
			_fire_repeat(aim)
	if _block_left > 0.0:
		_block_left -= delta
		if _block_left <= 0.0:
			_end_block()
	if _slam_left > 0.0:
		_slam_left -= delta
		if _slam_left <= 0.0:
			_do_slam()
	if _dash_left <= 0.0:
		return Vector2.ZERO
	_dash_left -= delta
	if _dash_left <= 0.0:
		if _dash_skill.action == SkillData.Action.LEAP:
			_land()
		else:
			_strike(_dash_skill, Vector2.from_angle(aim) * _dash_skill.area)
			effects.play_slash(_dash_skill, _area_mult)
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
	effects.flash_guard()
	Sfx.play(_block_skill.hit_sfx)
	return true


## 회피 등으로 진행 중인 돌진·막기·이펙트를 끊는다.
func cancel() -> void:
	_repeat_left = 0
	_dash_left = 0.0
	_slam_left = 0.0
	_end_block()
	effects.cancel()


## 원거리: 같은 베기 모션에 투사체만 날린다. 맞히면 근접과 같은 _hit_enemy(넉백은 맞은 위치 기준).
## 스킬 하나를 쓸 때 콤보 연속을 세고 강화 단계에 따른 범위·대미지·센 타격을 정한다. 평타(태그 없음)는 연속에 영향을 주지 않고 강화도 없다.
func _begin_boost(skill: SkillData) -> void:
	_boost_level = 0
	var tags: Array[StringName] = skill.combo_tags()
	if combo_table != null and not tags.is_empty():
		_boost_level = _chain.register(tags, RunManager.game_time(), combo_table, bonus_chain_time)
		Events.combo_chain_changed.emit(_chain.chain, ComboChain.count_for(_boost_level, combo_table), combo_table.chain_time + bonus_chain_time)
	_area_mult = ComboChain.scaled(skill.combo_area_scale, _boost_level, combo_table) if _boost_level > 0 else 1.0
	# 공통 규칙: 개수는 늘고 하나당 대미지는 줄어든다(모든 스킬에 같은 함수).
	_extra = ComboChain.extras(skill.combo_extra_count, _boost_level, combo_table) if skill.multi_allowed() else 0
	_damage_mult = ComboChain.damage_for(_boost_level, combo_table) * ComboChain.scaled(skill.combo_damage_scale, _boost_level, combo_table) if _extra > 0 else 1.0
	_boost_heavy = _boost_level > 0 and skill.combo_heavy
	if _boost_level > 0:
		rain.ring(global_position, skill.color(), _boost_level)
		Events.combo_boosted.emit(_chain.chain, _boost_level)


## RAIN: 커서 쪽에 rain_count(+강화 추가)개를 시간차로 떨어뜨린다. 하나씩 떨어질 때 _rain_impact가 판정한다.
func _cast_rain(skill: SkillData) -> void:
	var radius: float = skill.area * _area_mult
	rain.cast(skill, global_position, aim_point, skill.rain_count + _extra, radius, _rain_impact.bind(skill, radius, _damage_mult, _boost_heavy))


## 근접(베기·회전) 연타를 예약한다: 추가 개수만큼 REPEAT_INTERVAL 간격으로 같은 공격이 더 나간다.
func _start_repeat(skill: SkillData) -> void:
	if _extra <= 0 or skill.range_type != SkillData.RangeType.MELEE:
		return
	_repeat_skill = skill
	_repeat_left = _extra
	_repeat_timer = REPEAT_INTERVAL


func _fire_repeat(aim: float) -> void:
	_repeat_left -= 1
	_repeat_timer = REPEAT_INTERVAL
	_follow_up = true
	Sfx.play(_repeat_skill.cast_sfx)
	if _repeat_skill.action == SkillData.Action.SPIN:
		_strike(_repeat_skill, Vector2.ZERO)
		effects.play_spin(_repeat_skill)
	else:
		_strike(_repeat_skill, Vector2.from_angle(aim) * _repeat_skill.area)
		effects.play_slash(_repeat_skill, _area_mult)
	_follow_up = false


## 떨어진 자리에서 터진다. 쓴 때의 강화 값을 잠깐 끼워 판정한 뒤 되돌린다.
func _rain_impact(pos: Vector2, skill: SkillData, radius: float, damage_mult: float, heavy: bool) -> void:
	var saved: Array = [_area_mult, _damage_mult, _boost_heavy]
	_damage_mult = damage_mult
	_boost_heavy = heavy
	_strike(skill, pos - global_position, radius, pos)
	_area_mult = saved[0]
	_damage_mult = saved[1]
	_boost_heavy = saved[2]
	Sfx.play(skill.hit_sfx)


func _shoot(skill: SkillData, aim: float) -> void:
	if projectiles == null or skill.projectile_scene == null or skill.projectile_speed <= 0.0:
		return
	var lifetime: float = skill.projectile_range / skill.projectile_speed
	var on_hit: Callable = func(enemy: Enemy, at: Vector2) -> void: _on_projectile_hit(enemy, skill, at)
	# 콤보 강화: 투사체가 부채꼴로 더 나간다(가운데가 조준 방향).
	var count: int = 1 + _extra
	for i in count:
		var angle: float = aim + (i - (count - 1) / 2.0) * deg_to_rad(FAN_STEP_DEG)
		projectiles.acquire(skill.projectile_scene).launch_skill(global_position, Vector2.from_angle(angle), skill.projectile_speed, lifetime, skill.pierce_count, skill.color(), on_hit)


## 투사체가 맞았다. 폭발이 있으면 맞은 자리 원 안 모두(맞은 적 포함), 없으면 맞은 적만.
func _on_projectile_hit(enemy: Enemy, skill: SkillData, at: Vector2) -> void:
	if skill.explode_radius <= 0.0:
		_hit_enemy(enemy, skill, at)
		return
	_strike(skill, at - global_position, skill.explode_radius, at)
	effects.play_explosion(skill.color(), at, skill.explode_radius)


## 원 하나(중심 = 내 위치 + offset, 반지름 = radius, 기본 area) 안의 적을 모두 맞힌다. from = 넉백 기준점(기본 내 위치).
func _strike(skill: SkillData, offset: Vector2, radius: float = -1.0, from: Vector2 = Vector2.INF) -> void:
	_hit_query.collision_mask = hit_mask
	_hit_shape.radius = (radius if radius > 0.0 else skill.area * _area_mult)
	var center: Vector2 = global_position + offset
	_hit_query.transform = Transform2D(0.0, center)
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for hit in space.intersect_shape(_hit_query, MAX_HITS):
		var enemy: Enemy = hit["collider"] as Enemy
		if enemy == null:
			continue
		_sight_query.from = center
		_sight_query.to = enemy.global_position
		if space.intersect_ray(_sight_query).is_empty():
			_hit_enemy(enemy, skill, from)


## 적 하나에 스킬을 맞힌다(근접·원거리 공용). from = 넉백 기준점(기본: 내 위치). 배율 = 순서(그 적의 마지막 스킬) × 상황(그 적의 지금 상태) × 속성 상성. 평타는 콤보와 무관.
func _hit_enemy(enemy: Enemy, skill: SkillData, from: Vector2 = Vector2.INF) -> void:
	# 같은 프레임에 이미 죽은 적(충돌은 다음 프레임에 꺼짐)은 콤보 연출·HIT 수를 다시 내지 않는다.
	if enemy.is_dead():
		return
	if enemy.roll_miss():
		Events.attack_missed.emit(enemy.global_position)
		return
	if from == Vector2.INF:
		from = global_position
	var multiplier: float = 1.0
	var tags: Array[StringName] = skill.combo_tags()
	var reactions: Array[ReactionRule] = []
	if not tags.is_empty() and not _follow_up:
		var now: float = RunManager.game_time()
		var situation_tags: Array[StringName] = enemy.situation_tags(now, combo_table.chain_time)
		reactions = Reactions.find(situation_tags, tags, combo_table.reactions)
		var sequence: float = SkillCombo.sequence_multiplier(enemy.last_skill_tags, tags, now - enemy.last_skill_time, combo_table, bonus_chain_time)
		var situation: float = SkillCombo.situation_multiplier(situation_tags, tags, combo_table) * Reactions.multiplier(reactions)
		var affinity: float = SkillCombo.affinity_multiplier(tags, enemy.data.element, combo_table)
		multiplier = SkillCombo.final_multiplier(sequence * situation, affinity, combo_table)
		if not is_equal_approx(multiplier, 1.0):
			Events.combo_landed.emit(multiplier, enemy.global_position)
		enemy.remember_skill(tags, now)
	# 끊기는 배율 계산(예고중) 뒤에 한다.
	if skill.interrupts:
		enemy.interrupt_attack()
	var amount: int = DamageCalc.calculate(damage, skill.damage_multiplier * _damage_mult * weapon.damage_scale * weapon.trait_multiplier(tags, bonus_trait) * _focus_multiplier(enemy, skill), multiplier)
	# 속성 지형: 내가 선 자리의 지형과 같은 속성이면 세지고 반대 속성이면 약해진다(평타는 태그가 없어 영향 없음).
	if terrain != null:
		amount = maxi(1, roundi(amount * terrain.multiplier_at(global_position, tags)))
	# 방패형: 앞에서 맞으면 줄어든다(평타 포함). 깨는 태그(강타)면 방패가 깨진다.
	var shield: float = enemy.shield_scale(from, tags)
	if shield < 1.0:
		amount = maxi(1, roundi(amount * shield))
	var strength: int = maxi(skill.hit_strength, SkillData.HitStrength.HEAVY) if _boost_heavy else skill.hit_strength
	var push: float = skill.knockback + (skill.element.knockback_add if skill.element != null else 0.0)
	enemy.take_damage(amount, from.direction_to(enemy.global_position) * push * Feel.config.knockback_force, multiplier, strength)
	if weapon.focus_per_hit > 0.0 and enemy == _focus_enemy and enemy.is_dead():
		_focus_carry = true
	Events.damage_dealt.emit(amount, enemy.global_position, multiplier, not tags.is_empty())
	Events.hit_landed.emit(SkillData.HitStrength.FINISHER if enemy.is_dead() else strength, enemy.is_dead())
	_play_weapon_hit(enemy.global_position, from.direction_to(enemy.global_position))
	# 속성 파티클(불·물·번개). 색은 씬의 color_ramp가 정한다.
	if skill.element != null and skill.element.hit_effect != null and effect_pool != null:
		effect_pool.play(skill.element.hit_effect, enemy.global_position, Vector2.ZERO, Color.WHITE)
	Sfx.play(skill.hit_sfx)
	Events.enemy_hit_landed.emit()
	# 반응이 상태를 지운 뒤에 이번 속성 상태를 건다(융해: 빙결을 녹이고 화상).
	for reaction in reactions:
		_react(reaction, enemy, amount)
	for effect in skill.effects:
		enemy.apply_status(effect, amount)
	if skill.element != null:
		for effect in skill.element.effects:
			enemy.apply_status(effect, amount)


## 속성 반응: 상태 지우기, 이름 글자, 이펙트, 주변 적(맞은 적 제외)에게 대미지·상태. 주변 대미지는 콤보·반응을 다시 거치지 않는다(연쇄 방지).
func _react(reaction: ReactionRule, enemy: Enemy, amount: int) -> void:
	var at: Vector2 = enemy.global_position
	if reaction.consume_status:
		enemy.remove_status(reaction.status_tag)
	Events.reaction_triggered.emit(tr(reaction.display_name), at, reaction.color)
	if reaction.effect_scene != null and effect_pool != null:
		effect_pool.play(reaction.effect_scene, at, Vector2.ZERO, Color.WHITE)
	if reaction.radius <= 0.0:
		return
	_hit_query.collision_mask = hit_mask
	_hit_shape.radius = reaction.radius
	_hit_query.transform = Transform2D(0.0, at)
	var splash: int = roundi(amount * reaction.splash_ratio)
	for hit in get_world_2d().direct_space_state.intersect_shape(_hit_query, MAX_HITS):
		var other: Enemy = hit["collider"] as Enemy
		if other == null or other == enemy or other.is_dead():
			continue
		if splash > 0:
			other.take_damage(splash, Vector2.ZERO)
			# 평타 값으로 보낸다: 주변 적 수만큼 스킬 흔들림·멈춤이 겹치지 않게.
			Events.damage_dealt.emit(splash, other.global_position, 1.0, false)
		if reaction.splash_status != null:
			other.apply_status(reaction.splash_status, splash)
		if reaction.target_effect != null and effect_pool != null:
			effect_pool.play(reaction.target_effect, other.global_position, Vector2.ZERO, Color.WHITE)


## 들어 올린 방향(쓸 때 정함)으로 내려찍는다. 근접과 같은 _strike, 넉백은 내 위치 기준.
func _do_slam() -> void:
	effects.lower_weapon()
	Sfx.play(_slam_skill.cast_sfx)
	var center: Vector2 = _slam_dir * _slam_skill.hit_offset
	_strike(_slam_skill, center)
	effects.play_explosion(_slam_skill.color(), global_position + center, _slam_skill.area)


## 도약 착지: 내 주변 원(area)을 치고 충격파(내려찍기와 같은 번쩍 원)와 착지 이펙트(먼지).
func _land() -> void:
	Sfx.play(_dash_skill.cast_sfx)
	_strike(_dash_skill, Vector2.ZERO)
	effects.play_explosion(_dash_skill.color(), global_position, _dash_skill.area)
	if _dash_skill.land_effect != null and effect_pool != null:
		effect_pool.play(_dash_skill.land_effect, global_position, Vector2.ZERO, Color.WHITE)


func _end_block() -> void:
	_block_left = 0.0
	effects.hide_guard()


## 무기 강화 단계별 타격 이펙트(적의 기본 불꽃 위에 더한다).
func _play_weapon_hit(at: Vector2, dir: Vector2) -> void:
	if effect_pool == null:
		return
	if hit_spark != null:
		effect_pool.play(hit_spark, at, dir, hit_color)
	if hit_burst != null:
		effect_pool.play(hit_burst, at, Vector2.ZERO, hit_color, hit_burst_size)


## 집중 무기: 이번 타격의 배율을 돌려주고 쌓인 횟수를 갱신한다(꺼진 무기는 1).
func _focus_multiplier(enemy: Enemy, skill: SkillData) -> float:
	if weapon.focus_per_hit <= 0.0:
		return 1.0
	var now: float = RunManager.game_time()
	var same: bool = _focus_carry or (enemy == _focus_enemy and enemy.spawn_id == _focus_spawn_id)
	_focus_carry = false
	var count: int = FocusStack.stacks(_focus_count, same, now - _focus_time, weapon.focus_reset_time)
	_focus_enemy = enemy
	_focus_spawn_id = enemy.spawn_id
	# 집중 폭발: 쌓인 집중을 이 타격에 몰아 쓰고 처음부터.
	var burst: float = 1.0 + count * skill.focus_burst
	var kept: int = 0 if skill.focus_burst > 0.0 else count + 1
	_focus_count = kept
	_focus_time = now
	Events.focus_changed.emit(kept, FocusStack.multiplier(kept, weapon.focus_per_hit, weapon.focus_max + bonus_focus_max) - 1.0, weapon.focus_reset_time)
	return burst * FocusStack.multiplier(count, weapon.focus_per_hit, weapon.focus_max + bonus_focus_max)
