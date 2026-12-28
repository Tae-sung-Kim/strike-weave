class_name Loot
extends RefCounted
# 순수 함수: 적이 죽을 때 떨어뜨릴 아이템을 정한다. 상태는 부르는 쪽(RunManager)이 가진다.


## 떨어뜨릴 아이템(SkillData 원본, ElementData 또는 AccessoryData). 없으면 null.
## skills = 줄 수 있는 스킬(해금됨).
static func roll(chance: float, skills: Array[SkillData], runes: Array[ElementData], rune_ratio: float, rng: RandomNumberGenerator, accessories: Array[AccessoryData] = [], accessory_ratio: float = 0.0) -> Resource:
	if chance <= 0.0 or rng.randf() >= chance:
		return null
	if accessory_ratio > 0.0 and not accessories.is_empty() and rng.randf() < accessory_ratio:
		return pick_accessory(accessories, rng)
	var want_rune: bool = rng.randf() < rune_ratio
	if (want_rune or skills.is_empty()) and not runes.is_empty():
		return runes[rng.randi_range(0, runes.size() - 1)]
	if skills.is_empty():
		return null
	return skills[rng.randi_range(0, skills.size() - 1)]


## 장신구 중 하나(같은 확률). 없으면 null.
static func pick_accessory(accessories: Array[AccessoryData], rng: RandomNumberGenerator) -> AccessoryData:
	return accessories[rng.randi_range(0, accessories.size() - 1)] if not accessories.is_empty() else null


## 무기 강화에 비해 낮은 단계의 드랍 배율(1 = 그대로, 바로 앞 구간의 최저 단계까지는 loot_low_scale, 그보다 낮으면 0). bonus_levels = 무기의 특수 효과 단계.
static func stage_scale(level: int, bonus_levels: PackedInt32Array, stage: int, run: RunData) -> float:
	var full: int = 1
	var low: int = 1
	for i in mini(bonus_levels.size(), run.loot_full_stages.size()):
		if level >= bonus_levels[i]:
			low = full
			full = run.loot_full_stages[i]
	if stage >= full:
		return 1.0
	return run.loot_low_scale if stage >= low else 0.0


## stage단계에서 얻는 장신구 수치의 상한(범위 안 위치 0~1).
static func accessory_cap(stage: int, run: RunData) -> float:
	for i in run.accessory_cap_stages.size():
		if stage <= run.accessory_cap_stages[i]:
			return run.accessory_caps[i]
	return 1.0


## 여러 번 굴려 한 번이라도 나올 확률이 run_chance가 되게 하는 한 번당 확률(tries번 굴릴 때).
static func per_try(run_chance: float, tries: int) -> float:
	if run_chance <= 0.0 or tries <= 0:
		return 0.0
	return 1.0 - pow(1.0 - clampf(run_chance, 0.0, 1.0), 1.0 / tries)


## 보스 전리품만(trophy = true) 또는 일반 장신구만(false) 고른다.
static func accessories_of(accessories: Array[AccessoryData], trophy: bool) -> Array[AccessoryData]:
	var out: Array[AccessoryData] = []
	for a in accessories:
		if a != null and a.boss_trophy == trophy:
			out.append(a)
	return out


## 고유 속성 스킬 조각: 아직 안 열렸고 조각도 덜 모은 스킬 중 하나를 chance 확률로. 없으면 null.
## shards = 보관 중인 조각 수(스킬 id → 개수).
static func element_shard(skills: Array[SkillData], unlocked_ids: Array, shards: Dictionary, chance: float, rng: RandomNumberGenerator) -> SkillData:
	var open: Array[SkillData] = shard_candidates(skills, unlocked_ids, shards)
	if open.is_empty() or rng.randf() >= chance:
		return null
	return open[rng.randi_range(0, open.size() - 1)]


## 조각이 나올 수 있는 고유 속성 스킬(아직 안 열렸고 조각도 덜 모음).
static func shard_candidates(skills: Array[SkillData], unlocked_ids: Array, shards: Dictionary) -> Array[SkillData]:
	var open: Array[SkillData] = []
	for s in skills:
		if s != null and not unlocked_ids.has(String(s.id)) and shards.get(String(s.id), 0) < s.trophy_shards:
			open.append(s)
	return open
