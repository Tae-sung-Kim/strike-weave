class_name QuestRules
extends RefCounted
# 순수 함수: 지금 낀 스킬로 깰 수 있는 의뢰인가, 의뢰 뽑기.

const GROUND_TAGS: Array[StringName] = [&"fire", &"water", &"ice", &"lightning"]


## slots = 시작 스킬 칸(null = 빈 칸), boss_distance = 시작 단계에서 보스 단계까지 남은 단계 수(보스가 없으면 -1).
static func feasible(quest: QuestData, slots: Array[SkillData], table: ComboTable, boss_distance: int, boss_within: int) -> bool:
	match quest.kind:
		QuestData.Kind.REACTION:
			return _best(slots, table, quest.reaction_id)["reaction"]
		QuestData.Kind.COMBO:
			return _best(slots, table, "")["multiplier"] >= quest.min_multiplier
		QuestData.Kind.GROUND:
			return slots.any(func(s: SkillData) -> bool: return s != null and s.element != null and s.combo_tags().any(func(t: StringName) -> bool: return t in GROUND_TAGS))
		QuestData.Kind.BOSS_NO_BASIC:
			return boss_distance >= 0 and boss_distance <= boss_within and _has_skill(slots)
		QuestData.Kind.CLEAN_BOSS:
			return boss_distance >= 0 and boss_distance <= boss_within
		QuestData.Kind.BOOST, QuestData.Kind.NO_BASIC_STAGE:
			return _has_skill(slots)
	return true


static func _has_skill(slots: Array[SkillData]) -> bool:
	return slots.any(func(s: SkillData) -> bool: return s != null)


## 서로 다른 두 칸을 이어 쓸 때(앞 → 뒤): 반응이 나는가(reaction_id가 비면 아무 반응), 가장 높은 배율.
static func _best(slots: Array[SkillData], table: ComboTable, reaction_id: String) -> Dictionary:
	var out: Dictionary = {"reaction": false, "multiplier": 1.0}
	for i in slots.size():
		for j in slots.size():
			if i == j or slots[i] == null or slots[j] == null:
				continue
			var pair: Dictionary = SkillCombo.pair(slots[i], slots[j], table)
			for rule in pair["reactions"]:
				if reaction_id == "" or rule.display_name == reaction_id:
					out["reaction"] = true
			out["multiplier"] = maxf(out["multiplier"], pair["multiplier"])
	return out


## 같은 종류(적 60마리와 200마리)는 같이 내지 않는다.
## pool에서 taken에 없는 의뢰를 count개까지 겹치지 않게 뽑는다. shown에 없는 난이도부터 하나씩, 남는 자리는 쉬움·보통으로 채운다.
static func roll(pool: Array[QuestData], taken: Array[StringName], count: int, rng: RandomNumberGenerator, shown: Array[QuestData] = []) -> Array[QuestData]:
	var left: Array[QuestData] = pool.filter(func(q: QuestData) -> bool: return not q.id in taken)
	var out: Array[QuestData] = []
	var fresh: Callable = func(q: QuestData) -> bool: return not (shown + out).any(func(o: QuestData) -> bool: return o.kind == q.kind)
	for level: QuestData.Level in QuestData.Level.values():
		var same: Array[QuestData] = left.filter(func(q: QuestData) -> bool: return q.level == level and fresh.call(q))
		if out.size() < count and not same.is_empty() and not shown.any(func(q: QuestData) -> bool: return q.level == level):
			out.append(same[rng.randi_range(0, same.size() - 1)])
	left = left.filter(func(q: QuestData) -> bool: return q.level != QuestData.Level.HARD and fresh.call(q))
	while out.size() < count and not left.is_empty():
		out.append(left[rng.randi_range(0, left.size() - 1)])
		left = left.filter(fresh)
	return out
