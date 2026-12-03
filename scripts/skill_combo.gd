class_name SkillCombo
extends RefCounted
# 스킬 순서 콤보 계산(순수 함수). 근접/원거리 공용.


## 앞 스킬 태그 → 뒤 스킬 태그로 맞는 규칙의 배율을 모두 곱한다. 앞 스킬이 없거나 시간이 지났으면 1.0.
static func sequence_multiplier(prev_tags: Array[StringName], next_tags: Array[StringName], elapsed: float, table: ComboTable) -> float:
	if prev_tags.is_empty() or elapsed > table.chain_time:
		return 1.0
	var result: float = 1.0
	for rule in table.rules:
		if rule.from_tag in prev_tags and rule.to_tag in next_tags:
			result *= rule.multiplier
	return result


## 순서 콤보 배율 × 속성 상성 배율을 표의 범위로 자른다.
static func final_multiplier(sequence: float, affinity: float, table: ComboTable) -> float:
	return clampf(sequence * affinity, table.min_multiplier, table.max_multiplier)
