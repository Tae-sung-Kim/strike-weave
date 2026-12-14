class_name SkillUpgrade
extends RefCounted
# 순수 함수: 스킬 영구 강화(판 밖). 단계는 세이브(skill_levels), 수치는 RunData. 재료 = 재화 + 그 스킬의 조각(보관함).


static func cost(run: RunData, level: int) -> int:
	return run.skill_upgrade_cost_base * (level + 1) * (level + 1)


## n단계 → n+1단계 성공 확률(표가 모자라면 1). bonus = 연속 실패 보정(Pity).
static func success_rate(run: RunData, level: int, bonus: float = 0.0) -> float:
	if level < 0 or level >= run.skill_upgrade_rates.size():
		return 1.0
	return Pity.apply(clampf(run.skill_upgrade_rates[level], 0.0, 1.0), bonus)


static func shards_needed(level: int) -> int:
	return level + 1


static func can_upgrade(run: RunData, currency: int, shards: int, level: int) -> bool:
	return level < run.skill_max_level and currency >= cost(run, level) and shards >= shards_needed(level)


## 복사본 스킬에 영구 단계(와 고른 옵션)를 반영한다(원본 .tres는 바꾸지 않는다). 새 복사본을 돌려준다.
static func leveled(skill: SkillData, level: int, run: RunData, option_ids: Array = []) -> SkillData:
	var copy: SkillData = skill.duplicate()
	copy.damage_multiplier *= 1.0 + run.skill_damage_step * level
	copy.cooldown *= maxf(0.0, 1.0 - run.skill_cooldown_step * level)
	for perk in perks(skill, run):
		if level < int(perk["level"]):
			continue
		match perk["key"]:
			"PERK_AREA":
				copy.area *= 1.0 + run.perk_area_bonus
			"PERK_PIERCE":
				copy.pierce_count += run.perk_pierce
			"PERK_KNOCKBACK":
				copy.knockback *= 1.0 + run.perk_knockback_bonus
			"PERK_FINISHER", "PERK_FINISHER_AREA":
				if copy.area > 0.0:
					copy.area *= 1.0 + run.perk_finisher_area
				copy.hit_strength = maxi(copy.hit_strength, SkillData.HitStrength.HEAVY) as SkillData.HitStrength
	# 옵션 칸: 칸마다 열린 단계부터 고른 옵션을 적용한다(같은 옵션은 한 번만).
	var applied: Array[StringName] = []
	for slot in mini(option_ids.size(), run.option_unlock_levels.size()):
		var option_id: StringName = StringName(option_ids[slot])
		if level < run.option_unlock_levels[slot] or option_id == &"" or applied.has(option_id):
			continue
		for option in skill.options:
			if option != null and option.id == option_id:
				option.apply_to(copy)
				applied.append(option_id)
	return copy


## 이 스킬에 붙는 단계별 공통 효과 목록(단계 순). 항목 = {level, key(번역 키), value(글자에 넣는 수)}. 스킬에 맞지 않는 효과(범위 0인 스킬의 범위 등)는 뺀다.
static func perks(skill: SkillData, run: RunData) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var has_area: bool = skill.area > 0.0
	if has_area:
		list.append({"level": run.perk_area_level, "key": "PERK_AREA", "value": roundi(run.perk_area_bonus * 100.0)})
	if skill.projectile_scene != null and skill.explode_radius <= 0.0:
		list.append({"level": run.perk_reach_level, "key": "PERK_PIERCE", "value": run.perk_pierce})
	elif skill.knockback > 0.0:
		list.append({"level": run.perk_reach_level, "key": "PERK_KNOCKBACK", "value": roundi(run.perk_knockback_bonus * 100.0)})
	list.append({"level": run.perk_finisher_level, "key": "PERK_FINISHER_AREA" if has_area else "PERK_FINISHER", "value": roundi(run.perk_finisher_area * 100.0)})
	return list
