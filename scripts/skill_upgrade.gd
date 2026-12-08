class_name SkillUpgrade
extends RefCounted
# 순수 함수: 스킬 영구 강화(판 밖). 단계는 세이브(skill_levels), 수치는 RunData. 재료 = 재화 + 그 스킬의 조각(보관함).


static func cost(run: RunData, level: int) -> int:
	return run.skill_upgrade_cost_base * (level + 1) * (level + 1)


static func shards_needed(level: int) -> int:
	return level + 1


static func can_upgrade(run: RunData, currency: int, shards: int, level: int) -> bool:
	return level < run.skill_max_level and currency >= cost(run, level) and shards >= shards_needed(level)


## 복사본 스킬에 영구 단계를 반영한다(원본 .tres는 바꾸지 않는다). 새 복사본을 돌려준다.
static func leveled(skill: SkillData, level: int, run: RunData) -> SkillData:
	var copy: SkillData = skill.duplicate()
	copy.damage_multiplier *= 1.0 + run.skill_damage_step * level
	copy.cooldown *= maxf(0.0, 1.0 - run.skill_cooldown_step * level)
	return copy
