class_name SkillCaster
extends Node2D
# 책임: 평타·스킬 실행(판정, 대미지는 DamageCalc, 콤보는 SkillCombo), 돌진 베기 미끄러짐, 내려찍기 지연, 막기 판정.
# 그림은 SkillEffects가 그린다.
# Player의 자식(원점 = 플레이어 위치). 입력·이동·쿨타임은 Player가 한다. 돌진 속도는 update()로 돌려준다.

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
## 바닥 자국 풀(Arena가 넣는다. 없으면 안 남긴다).
var mark_pool: MarkPool
## 속성 스킬이 닿은 자리를 Arena에 알린다(바닥 반응): func(tags, at, radius, damage). 없으면 안 알린다.
var ground_touched: Callable
var hit_spark: PackedScene
var hit_burst: PackedScene
var hit_burst_size: float = 1.0
var hit_color: Color = Color.WHITE
var combo_table: ComboTable
## 무기 강화 단계 보너스(WeaponBonus). Player가 판 시작 때 채운다.
var bonus_chain_time: float = 0.0
var bonus_trait: float = 0.0
## 보스에게 주는 대미지 보너스(장신구, 0.1 = +10%).
var bonus_boss_damage: float = 0.0
## 속성 스킬 대미지 보너스(장신구 옵션, {속성 id: 비율}).
var bonus_element: Dictionary = {}
var bonus_focus_max: float = 0.0
var hit_mask: int = 2
## RAIN 낙하 지점: 커서 월드 좌표(Player가 매 프레임 넣음). 영역·방 모양 판정은 rain(SkillRain)에 Arena가 넣는다.
var aim_point: Vector2 = Vector2.ZERO
## 낙하·빛 고리 표시(_ready에서 만든다).
var rain: SkillRain
## 번개 사슬 표시·대상 고르기(_ready에서 만든다)와 후퇴 사격 미끄러짐.
var chain: SkillChain
var _recoil: SkillRecoil = SkillRecoil.new()
## 적 하나에 맞았을 때의 처리(_ready에서 만든다).
var _hit: SkillHit

var _dash_skill: SkillData
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_left: float = 0.0
var _block_skill: SkillData
var _slam_skill: SkillData
## 내려찍기 판정 원의 중심(쓸 때 정함, 월드 좌표). 앞쪽 내려찍기는 INF(칠 때 내 앞).
var _slam_at: Vector2 = Vector2.INF
var _slam_dir: Vector2 = Vector2.RIGHT
var _slam_left: float = 0.0
var _block_left: float = 0.0
## 이번 막기에서 반격 폭발을 이미 썼나(막기마다 한 번).
var _countered: bool = false
## 집중 무기 쌓임.
var focus: FocusTracker = FocusTracker.new()
## 콤보 연속과 지금 쓴 스킬의 강화 효과(use에서 정함, 맞는 순간 SkillHit이 씀). 낙하처럼 늦게 맞는 것은 _rain_impact가 자기 값으로 잠깐 바꿔 끼운다.
var boost: SkillBoost = SkillBoost.new()
## 같은 스킬이 더 나가는 개수(boost.extra): 근접은 연타로 _repeat_*가 이어서 친다. 연타 중 맞은 타격은 순서 콤보 계산에서 뺀다(follow_up).
var _repeat_skill: SkillData
var _repeat_left: int = 0
var _repeat_timer: float = 0.0
var follow_up: bool = false
## 쓴 뒤 아직 쿨타임을 줄이지 않은 스킬 → 이번에 이미 맞은 적(인스턴스 id → true). 한 번 쓸 때 한 번만 줄인다.
var _can_cut: Dictionary = {}
## 이 시각(RunManager.game_time) 전에는 콤보를 맞혀도 쿨타임이 줄지 않는다.
var _next_cut_time: float = 0.0
## 이번에 쓴 스킬 → {[적 인스턴스 id, spawn_id] → 첫 타의 순서 배율}. 여러 발·낙하의 나머지 타격도 같은 배율을 받는다.
var _cast_orders: Dictionary = {}


func _ready() -> void:
	_hit = SkillHit.new(self)
	rain = SkillRain.new()
	add_child(rain)
	chain = SkillChain.new()
	add_child(chain)


## 스킬(평타 포함)을 쓴다. aim = 조준 각도. 모션 시간(초)을 돌려준다.
func use(skill: SkillData, aim: float) -> float:
	_repeat_left = 0
	_can_cut[skill] = {}
	_cast_orders[skill] = {}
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
			_hit.strike(skill, Vector2.ZERO)
			effects.play_spin(skill, boost.area_mult)
			_start_repeat(skill)
		SkillData.Action.RAIN:
			_cast_rain(skill)
		SkillData.Action.SLAM:
			_slam_skill = skill
			_slam_dir = Vector2.from_angle(aim)
			_slam_at = (global_position + (aim_point - global_position).limit_length(skill.cast_range)).clamp(rain.bounds.position, rain.bounds.end) if skill.cast_range > 0.0 else Vector2.INF
			_slam_left = skill.hit_delay
			if skill.hit_delay <= 0.0:
				_do_slam()
				return skill.motion_time
			effects.raise_weapon(skill.hit_delay)
			return skill.hit_delay + skill.motion_time
		SkillData.Action.BLOCK:
			_block_skill = skill
			_block_left = skill.block_time
			_countered = false
			effects.show_guard(skill)
			return skill.block_time
		_:
			if skill.range_type == SkillData.RangeType.RANGED:
				_shoot(skill, aim)
				_recoil.start(aim, skill.recoil_distance, skill.recoil_time)
			else:
				_hit.strike(skill, Vector2.from_angle(aim) * skill.area)
			effects.play_slash(skill, boost.area_mult)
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
	if _recoil.active():
		return _recoil.tick(delta)
	if _dash_left <= 0.0:
		return Vector2.ZERO
	_dash_left -= delta
	if _dash_left <= 0.0:
		if _dash_skill.action == SkillData.Action.LEAP:
			_land()
		else:
			_hit.strike(_dash_skill, Vector2.from_angle(aim) * _dash_skill.area)
			effects.play_slash(_dash_skill, boost.area_mult)
		return Vector2.ZERO
	return _dash_dir * (_dash_skill.dash_distance / _dash_skill.dash_time)


func is_dashing() -> bool:
	return _dash_left > 0.0 or _recoil.active()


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
	if _block_skill.block_counter and not _countered:
		_countered = true
		_hit.strike(_block_skill, Vector2.ZERO)
		effects.play_explosion(_block_skill.color(), global_position, _block_skill.area * boost.area_mult)
	return true


## 지금 이 적에게 이 스킬을 맞히면 나올 배율과 반응(ComboHint).
func combo_on(enemy: Enemy, skill: SkillData) -> Dictionary:
	return _hit.combo_on(enemy, skill)


## 이번에 쓴 skill이 이 적을 처음 맞혔을 때의 순서 배율. 처음이면 0.
func cast_order(skill: SkillData, enemy: Enemy) -> float:
	return _cast_orders.get(skill, {}).get([enemy.get_instance_id(), enemy.spawn_id], 0.0)


func keep_cast_order(skill: SkillData, enemy: Enemy, order: float) -> void:
	if _cast_orders.has(skill):
		_cast_orders[skill][[enemy.get_instance_id(), enemy.spawn_id]] = order


## 스킬이 적에게 맞을 때마다 부른다. good = 순서 콤보면 나머지 스킬 쿨타임을 줄인다(이번에 쓴 것으로는 처음 한 번만).
## 이번에 이미 맞은 적은 뺀다: 여러 번 떨어지는 스킬이 자기 첫 타격에 이어진 것으로 세지 않게.
func cut_cooldowns(skill: SkillData, enemy: Enemy, good: bool) -> void:
	if not _can_cut.has(skill) or _can_cut[skill].has(enemy.get_instance_id()):
		return
	_can_cut[skill][enemy.get_instance_id()] = true
	if good and combo_table.bonus_cooldown_ratio > 0.0 and RunManager.game_time() >= _next_cut_time:
		_can_cut.erase(skill)
		_next_cut_time = RunManager.game_time() + combo_table.bonus_cooldown_gap
		Events.cooldowns_cut.emit(combo_table.bonus_cooldown_ratio, skill)


## 회피 등으로 진행 중인 돌진·막기·이펙트를 끊는다.
func cancel() -> void:
	_repeat_left = 0
	_dash_left = 0.0
	_recoil.cancel()
	_slam_left = 0.0
	_end_block()
	effects.cancel()


## 원거리: 같은 베기 모션에 투사체만 날린다. 맞히면 근접과 같은 SkillHit(넉백은 맞은 위치 기준).
## 스킬 하나를 쓸 때 콤보 연속을 세고 강화 단계에 따른 범위·대미지·센 타격을 정한다. 평타(태그 없음)는 연속에 영향을 주지 않고 강화도 없다.
func _begin_boost(skill: SkillData) -> void:
	boost.begin(skill, combo_table, RunManager.game_time(), bonus_chain_time)
	effects.power = 1.0 if SaveManager.get_setting("less_skill_fx") else _fx_power()
	if combo_table != null and not skill.combo_tags().is_empty():
		Events.combo_chain_changed.emit(boost.chain.chain, ComboChain.count_for(boost.level, combo_table), combo_table.chain_time + bonus_chain_time)
	if boost.level > 0:
		rain.ring(global_position, skill.color(), boost.level)
		Events.combo_boosted.emit(boost.chain.chain, boost.level)


## RAIN: 커서 쪽에 rain_count(+강화 추가)개를 시간차로 떨어뜨린다. 하나씩 떨어질 때 _rain_impact가 판정한다.
func _cast_rain(skill: SkillData) -> void:
	var radius: float = skill.area * boost.area_mult
	rain.cast(skill, global_position, aim_point, skill.rain_count + boost.extra, radius, _rain_impact.bind(skill, radius, boost.snapshot()))


## 근접(베기·회전) 연타를 예약한다: 추가 개수만큼 REPEAT_INTERVAL 간격으로 같은 공격이 더 나간다.
func _start_repeat(skill: SkillData) -> void:
	if boost.extra <= 0 or skill.range_type != SkillData.RangeType.MELEE:
		return
	_repeat_skill = skill
	_repeat_left = boost.extra
	_repeat_timer = REPEAT_INTERVAL


func _fire_repeat(aim: float) -> void:
	_repeat_left -= 1
	_repeat_timer = REPEAT_INTERVAL
	follow_up = true
	Sfx.play(_repeat_skill.cast_sfx)
	if _repeat_skill.action == SkillData.Action.SPIN:
		_hit.strike(_repeat_skill, Vector2.ZERO)
		effects.play_spin(_repeat_skill, boost.area_mult)
	else:
		_hit.strike(_repeat_skill, Vector2.from_angle(aim) * _repeat_skill.area)
		effects.play_slash(_repeat_skill, boost.area_mult)
	follow_up = false


## 떨어진 자리에서 터진다. 쓴 때의 강화 값을 잠깐 끼워 판정한 뒤 되돌린다.
func _rain_impact(pos: Vector2, skill: SkillData, radius: float, cast_boost: Array) -> void:
	var saved: Array = boost.snapshot()
	boost.restore(cast_boost)
	_hit.strike(skill, pos - global_position, radius, pos)
	boost.restore(saved)
	Sfx.play(skill.hit_sfx)


func _shoot(skill: SkillData, aim: float) -> void:
	if projectiles == null or skill.projectile_scene == null or skill.projectile_speed <= 0.0:
		return
	var lifetime: float = skill.projectile_range / skill.projectile_speed
	# 맞기 전에 다른 공격을 써도 쏠 때의 강화 값으로 맞게 잠깐 끼웠다가 되돌린다.
	var cast_boost: Array = boost.snapshot()
	var on_hit: Callable = func(enemy: Enemy, at: Vector2) -> void:
		var current: Array = boost.snapshot()
		boost.restore(cast_boost)
		_on_projectile_hit(enemy, skill, at)
		boost.restore(current)
	# 콤보 강화: 투사체가 부채꼴로 더 나간다(가운데가 조준 방향).
	var count: int = maxi(1, skill.multi_shot) + boost.extra
	for i in count:
		var angle: float = aim + (i - (count - 1) / 2.0) * deg_to_rad(FAN_STEP_DEG)
		projectiles.acquire(skill.projectile_scene).launch_skill(global_position, Vector2.from_angle(angle), skill.projectile_speed, lifetime, skill.pierce_count, skill.color(), on_hit)


## 투사체가 맞았다. 폭발이 있으면 맞은 자리 원 안 모두(맞은 적 포함), 없으면 맞은 적만.
func _on_projectile_hit(enemy: Enemy, skill: SkillData, at: Vector2) -> void:
	if skill.explode_radius <= 0.0:
		_hit.hit(enemy, skill, at)
		if skill.chain_count > 0:
			_chain_hits(enemy, skill)
		touch_ground(skill, at, 0.0)
		return
	_hit.strike(skill, at - global_position, skill.explode_radius, at)
	effects.play_explosion(skill.color(), at, skill.explode_radius)



## 번개 사슬: 맞은 적 근처 적에게 튄다. 튄 타격은 순서 콤보에 끼지 않고(follow_up), 튈 때마다 대미지가 줄어든다.
func _chain_hits(origin: Enemy, skill: SkillData) -> void:
	var saved: Array = boost.snapshot()
	follow_up = true
	chain.spread(origin, skill, hit_mask, func(target: Enemy, hop: int) -> void:
		boost.damage_mult = saved[0] * pow(skill.chain_falloff, hop)
		_hit.hit(target, skill))
	follow_up = false
	boost.restore(saved)


## 들어 올린 방향(쓸 때 정함)으로 내려찍는다. 근접과 같은 _strike, 넉백은 내 위치 기준.
func _do_slam() -> void:
	effects.lower_weapon()
	Sfx.play(_slam_skill.cast_sfx)
	var center: Vector2 = _slam_dir * _slam_skill.hit_offset
	if _slam_at != Vector2.INF:
		center = _slam_at - global_position
	# 넉백과 방패 방향은 내 위치 기준: 적 뒤쪽에 터져도 끌려오거나 방패를 무시하지 않는다.
	_hit.strike(_slam_skill, center)
	effects.play_explosion(_slam_skill.color(), global_position + center, _slam_skill.area * boost.area_mult)


## 도약 착지: 내 주변 원(area)을 치고 충격파(내려찍기와 같은 번쩍 원)와 착지 이펙트(먼지).
func _land() -> void:
	Sfx.play(_dash_skill.cast_sfx)
	_hit.strike(_dash_skill, Vector2.ZERO)
	effects.play_explosion(_dash_skill.color(), global_position, _dash_skill.area * boost.area_mult)
	if _dash_skill.land_effect != null and effect_pool != null:
		effect_pool.play(_dash_skill.land_effect, global_position, Vector2.ZERO, Color.WHITE)


## 속성 스킬의 범위 타격 자리에 바닥 자국을 남긴다(연타의 추가 타격, 연출 줄이기 설정, 약한 무기에서는 안 남긴다).
func leave_mark(skill: SkillData, at: Vector2, radius: float) -> void:
	if mark_pool == null or follow_up or skill.element == null or SaveManager.get_setting("less_skill_fx"):
		return
	var fx: ElementFx = effects.element_fx
	var tier: int = fx.tier(effects.fx_level())
	if fx.mark_size[tier] <= 0.0:
		return
	for look: ElementData in skill.element.looks():
		if look.ground_mark != null:
			mark_pool.lay(look.ground_mark, at, radius * effects.mark_scale * fx.mark_size[tier], _fx_power(), fx.mark_alpha[tier], fx.mark_hold[tier])


## 속성 스킬이 at 둘레 radius에 닿았다(연타의 추가 타격은 빼서 한 번만).
func touch_ground(skill: SkillData, at: Vector2, radius: float) -> void:
	if ground_touched.is_valid() and not follow_up and skill.element != null:
		ground_touched.call(skill.combo_tags(), at, radius, damage)


## 콤보 강화 단계에 따른 연출 세기(1 = 기본).
func _fx_power() -> float:
	return 1.0 + boost.level * effects.power_per_level


func _end_block() -> void:
	_block_left = 0.0
	effects.hide_guard()


## 무기 강화 단계별 타격 이펙트(적의 기본 불꽃 위에 더한다).
func play_weapon_hit(at: Vector2, dir: Vector2) -> void:
	if effect_pool == null:
		return
	if hit_spark != null:
		effect_pool.play(hit_spark, at, dir, hit_color)
	if hit_burst != null:
		effect_pool.play(hit_burst, at, Vector2.ZERO, hit_color, hit_burst_size)

