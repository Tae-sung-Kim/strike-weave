class_name SkillCombo
extends RefCounted
# 스킬 순서·상황 콤보 계산(순수 함수). 근접/원거리 공용. 규칙 태그 "*"는 아무 태그와 맞는다.

const ANY: StringName = &"*"


static func _matches(rule_tag: StringName, tags: Array[StringName]) -> bool:
	return rule_tag == ANY or rule_tag in tags


## 앞 스킬 태그 → 뒤 스킬 태그로 맞는 규칙의 배율을 모두 곱한다. 앞 스킬이 없거나 시간이 지났으면 1.0.
static func sequence_multiplier(prev_tags: Array[StringName], next_tags: Array[StringName], elapsed: float, table: ComboTable, extra_time: float = 0.0) -> float:
	if prev_tags.is_empty() or elapsed > table.chain_time + extra_time:
		return 1.0
	var result: float = 1.0
	for rule in table.rules:
		if _matches(rule.from_tag, prev_tags) and _matches(rule.to_tag, next_tags) and not rule.skip_from.any(prev_tags.has):
			result *= rule.multiplier
	return result


## 상황 태그(적이 지금 예고 중 = 예고중, 막힌 직후 = 막힘 등) → 뒤 태그. 시간 제한 없이 지금 상태로 본다.
static func situation_multiplier(situation_tags: Array[StringName], next_tags: Array[StringName], table: ComboTable) -> float:
	return sequence_multiplier(situation_tags, next_tags, 0.0, table)



## 공격 태그 → 적 속성 상성 배율. 무속성 적이거나 맞는 규칙이 없으면 1.0.
static func affinity_multiplier(attack_tags: Array[StringName], enemy_element: StringName, table: ComboTable) -> float:
	if enemy_element == &"":
		return 1.0
	var result: float = 1.0
	for rule in table.affinity_rules:
		if rule.from_tag in attack_tags and rule.to_tag == enemy_element:
			result *= rule.multiplier
	return result


## 콤보 배율(순서 × 상황) × 속성 상성 배율을 표의 범위로 자른다.
static func final_multiplier(sequence: float, affinity: float, table: ComboTable) -> float:
	return clampf(sequence * affinity, table.min_multiplier, table.max_multiplier)


## prev 스킬에 맞은 적에게 next 스킬을 바로 이어 맞힐 때: {"multiplier": 배율(적 속성 상성 제외), "reactions": 터지는 반응}. 장착 화면 미리보기와 의뢰 판정이 쓴다.
static func pair(prev: SkillData, next: SkillData, table: ComboTable) -> Dictionary:
	var tags: Array[StringName] = next.combo_tags()
	var status: Array[StringName] = _status_tags(prev)
	var found: Array[ReactionRule] = Reactions.find(status, tags, table.reactions)
	var sequence: float = sequence_multiplier(prev.combo_tags(), tags, 0.0, table) * situation_multiplier(status, tags, table) * Reactions.multiplier(found)
	return {"multiplier": final_multiplier(sequence, 1.0, table), "reactions": found}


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
