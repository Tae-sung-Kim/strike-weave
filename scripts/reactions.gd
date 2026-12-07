class_name Reactions
extends RefCounted
# 순수 함수: 적의 상태 태그와 맞힌 공격 태그로 터질 속성 반응을 찾는다.


## status_tags = 적의 지금 상태 태그(화상 등), hit_tags = 공격 태그(스킬 + 속성). 맞는 규칙 모두(표 순서).
static func find(status_tags: Array[StringName], hit_tags: Array[StringName], rules: Array[ReactionRule]) -> Array[ReactionRule]:
	var result: Array[ReactionRule] = []
	for rule in rules:
		if rule != null and rule.status_tag in status_tags and rule.element_tag in hit_tags:
			result.append(rule)
	return result


## 터진 반응들의 배율 곱.
static func multiplier(found: Array[ReactionRule]) -> float:
	var result: float = 1.0
	for rule in found:
		result *= rule.multiplier
	return result
