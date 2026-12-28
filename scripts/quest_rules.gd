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
			return boss_distance >= 0 and boss_distance <= boss_within and slots.any(func(s: SkillData) -> bool: return s != null)
	return true


## 서로 다른 두 칸을 이어 쓸 때(앞 → 뒤): 반응이 나는가(reaction_id가 비면 아무 반응), 가장 높은 배율.
static func _best(slots: Array[SkillData], table: ComboTable, reaction_id: String) -> Dictionary:
	var out: Dictionary = {"reaction": false, "multiplier": 1.0}
	for i in slots.size():
		for j in slots.size():
			if i == j or slots[i] == null or slots[j] == null:
				continue
			var tags: Array[StringName] = slots[j].combo_tags()
			var status: Array[StringName] = _status_tags(slots[i])
			var found: Array[ReactionRule] = Reactions.find(status, tags, table.reactions)
			for rule in found:
				if reaction_id == "" or rule.display_name == reaction_id:
					out["reaction"] = true
			var mult: float = SkillCombo.sequence_multiplier(slots[i].combo_tags(), tags, 0.0, table) * SkillCombo.situation_multiplier(status, tags, table) * Reactions.multiplier(found)
			out["multiplier"] = maxf(out["multiplier"], mult)
	return out


## 이 스킬이 맞은 적에게 남기는 상태 태그.
static func _status_tags(skill: SkillData) -> Array[StringName]:
	var out: Array[StringName] = []
	var effects: Array[StatusEffect] = skill.effects.duplicate()
	if skill.element != null:
		effects.append_array(skill.element.effects)
	for e in effects:
		if e != null and e.tag != &"":
			out.append(e.tag)
	return out


## pool에서 taken에 없는 의뢰를 count개까지 겹치지 않게 뽑는다.
static func roll(pool: Array[QuestData], taken: Array[StringName], count: int, rng: RandomNumberGenerator) -> Array[QuestData]:
	var left: Array[QuestData] = pool.filter(func(q: QuestData) -> bool: return not q.id in taken)
	var out: Array[QuestData] = []
	while out.size() < count and not left.is_empty():
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out
