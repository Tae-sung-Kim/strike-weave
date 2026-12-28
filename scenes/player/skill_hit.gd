class_name SkillHit
extends RefCounted
# 책임: 적 하나에 스킬이 맞았을 때의 처리(콤보·상황·상성 배율, 대미지 계산, 지형·방패 보정, 넉백, 신호, 이펙트, 상태 효과). 근접·원거리 공용.
# SkillCaster가 만들어 쓴다. 판정에 쓰는 값(무기·대미지·콤보표·강화·집중 등)은 caster에서 읽는다.

var caster: SkillCaster

# shortcut: 한 번에 32마리까지만 맞는다. 웨이브에서 적이 빽빽해지면 늘리거나 @export로 올린다.
const MAX_HITS: int = 32
## 장애물 물리 레이어. 타격 중심에서 적까지 이 레이어가 가로막으면 맞지 않는다.
const OBSTACLE_MASK: int = 32

var _shape: CircleShape2D = CircleShape2D.new()
var _query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _sight: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.new()

func _init(owner: SkillCaster) -> void:
	caster = owner
	_query.shape = _shape
	_sight.collision_mask = OBSTACLE_MASK

## 적 하나에 스킬을 맞힌다(근접·원거리 공용). from = 넉백 기준점(기본: 내 위치). 배율 = 순서(그 적의 마지막 스킬) × 상황(그 적의 지금 상태) × 속성 상성. 평타는 콤보와 무관.
func hit(enemy: Enemy, skill: SkillData, from: Vector2 = Vector2.INF) -> void:
	# 같은 프레임에 이미 죽은 적(충돌은 다음 프레임에 꺼짐)은 콤보 연출·HIT 수를 다시 내지 않는다.
	if enemy.is_dead():
		return
	if from == Vector2.INF:
		from = caster.global_position
	var multiplier: float = 1.0
	var tags: Array[StringName] = skill.combo_tags()
	var reactions: Array[ReactionRule] = []
	if not tags.is_empty() and not caster.follow_up:
		var combo: Dictionary = combo_on(enemy, skill, caster.cast_order(skill, enemy))
		caster.keep_cast_order(skill, enemy, combo["order"])
		multiplier = combo["multiplier"]
		reactions = combo["reactions"]
		caster.cut_cooldowns(skill, enemy, combo["good"])
		if not is_equal_approx(multiplier, 1.0):
			Events.combo_landed.emit(multiplier, enemy.global_position)
		enemy.remember_skill(tags, RunManager.game_time(), skill.color())
	# 끊기는 배율 계산(예고중) 뒤에 한다.
	if skill.interrupts:
		enemy.interrupt_attack()
	var amount: int = DamageCalc.calculate(caster.damage, skill.damage_multiplier * (caster.combo_table.no_rune_damage_scale if skill.element == null and not tags.is_empty() else 1.0) * caster.boost.damage_mult * caster.weapon.damage_scale * caster.weapon.trait_multiplier(tags, caster.bonus_trait) * caster.focus.multiplier(enemy, skill, caster.weapon, caster.bonus_focus_max, RunManager.game_time()), multiplier)
	# 방패형: 앞에서 맞으면 줄어든다(평타 포함). 깨는 태그(강타)면 방패가 깨진다.
	# 장신구 속성 옵션: 스킬 태그에 그 속성이 있으면 세게(합성 속성은 재료 속성 둘 다 받는다).
	if not caster.bonus_element.is_empty():
		var element_bonus: float = 0.0
		for t in tags:
			element_bonus += float(caster.bonus_element.get(t, 0.0))
		if element_bonus > 0.0:
			amount = roundi(amount * (1.0 + element_bonus))
	# 보스 전리품 장신구: 보스에게 더 세게.
	if enemy.data.is_boss and caster.bonus_boss_damage > 0.0:
		amount = roundi(amount * (1.0 + caster.bonus_boss_damage))
	var shield: float = enemy.shield_scale(from, tags)
	if shield < 1.0:
		amount = maxi(1, roundi(amount * shield))
	var strength: int = maxi(skill.hit_strength, SkillData.HitStrength.HEAVY) if caster.boost.heavy else skill.hit_strength
	var push: float = skill.knockback + (skill.element.knockback_add if skill.element != null else 0.0)
	# 지형까지 반영된 실제 대미지는 표시·흡혈에만 쓴다(튀는 대미지·상태는 맞는 적의 지형을 따로 받는다).
	var dealt: int = enemy.take_damage(amount, from.direction_to(enemy.global_position) * push * Feel.config.knockback_force, multiplier, strength)
	if caster.weapon.focus_per_hit > 0.0:
		caster.focus.carry_if_killed(enemy)
	Events.damage_dealt.emit(dealt, enemy.global_position, multiplier, not tags.is_empty())
	if not tags.is_empty():
		Events.skill_damage_dealt.emit(dealt, enemy.data.is_boss, skill)
	Events.hit_landed.emit(SkillData.HitStrength.FINISHER if enemy.is_dead() else strength, enemy.is_dead())
	caster.play_weapon_hit(enemy.global_position, from.direction_to(enemy.global_position))
	# 속성 파티클(불·물·번개). 색은 씬의 color_ramp가 정한다.
	if skill.element != null and caster.effect_pool != null:
		var fx: ElementFx = caster.effects.element_fx
		var density: float = fx.hit_density[fx.tier(caster.effects.fx_level())]
		for look: ElementData in skill.element.looks():
			if look.hit_effect != null:
				caster.effect_pool.play(look.hit_effect, enemy.global_position, Vector2.ZERO, Color.WHITE, 1.0, 1, density)
	Sfx.play(skill.hit_sfx)
	Events.enemy_hit_landed.emit()
	# 반응이 상태를 지운 뒤에 이번 속성 상태를 건다(융해: 빙결을 녹이고 화상).
	for reaction in reactions:
		ReactionEffects.apply(reaction, enemy, amount, caster.get_world_2d(), caster.hit_mask, caster.effect_pool)
	for effect in skill.effects:
		enemy.apply_status(effect, amount)
	if skill.element != null:
		for effect in skill.element.effects:
			enemy.apply_status(effect, amount)

## 지금 이 적에게 이 스킬을 맞히면: {"multiplier": 배율(순서 × 상황 × 상성), "good": 순서·상황이 맞았나(상성만 유리한 것은 아님, 쿨타임이 줄어드는 조건), "reactions": 터질 반응}. 타격과 스킬 칸 표시(ComboHint)가 같이 쓴다.
func combo_on(enemy: Enemy, skill: SkillData, order: float = 0.0) -> Dictionary:
	var table: ComboTable = caster.combo_table
	var tags: Array[StringName] = skill.combo_tags()
	var now: float = RunManager.game_time()
	var situation_tags: Array[StringName] = enemy.situation_tags(now, table.chain_time)
	var reactions: Array[ReactionRule] = Reactions.find(situation_tags, tags, table.reactions)
	var sequence: float = order if order > 0.0 else SkillCombo.sequence_multiplier(enemy.last_skill_tags, tags, now - enemy.last_skill_time, table, caster.bonus_chain_time)
	var situation: float = SkillCombo.situation_multiplier(situation_tags, tags, table) * Reactions.multiplier(reactions)
	var affinity: float = SkillCombo.affinity_multiplier(tags, enemy.data.element, table)
	return {"multiplier": SkillCombo.final_multiplier(sequence * situation, affinity, table), "good": sequence * situation > 1.001, "order": sequence, "reactions": reactions}


## 원 하나(중심 = 캐스터 위치 + offset, 반지름 = radius, 기본 area) 안의 적을 모두 맞힌다. from = 넉백 기준점(기본 캐스터 위치).
func strike(skill: SkillData, offset: Vector2, radius: float = -1.0, from: Vector2 = Vector2.INF) -> void:
	_query.collision_mask = caster.hit_mask
	_shape.radius = (radius if radius > 0.0 else skill.area * caster.boost.area_mult)
	var center: Vector2 = caster.global_position + offset
	_query.transform = Transform2D(0.0, center)
	caster.leave_mark(skill, center, _shape.radius)
	var space: PhysicsDirectSpaceState2D = caster.get_world_2d().direct_space_state
	for found in space.intersect_shape(_query, MAX_HITS):
		var enemy: Enemy = found["collider"] as Enemy
		if enemy == null:
			continue
		_sight.from = center
		_sight.to = enemy.global_position
		if space.intersect_ray(_sight).is_empty():
			hit(enemy, skill, from)
	# 바닥 반응은 맞힌 뒤에: 이번 타격이 자기가 막 건 상태로 반응하지 않게.
	caster.touch_ground(skill, center, _shape.radius)

