class_name TerrainRules
extends RefCounted
# 순수 함수: 속성 지형 위에서 공격의 속성에 따른 배율.


## 공격 태그(tags)가 지형 속성과 같으면 boost, 반대 속성이면 penalty, 둘 다 아니면 1. 둘 다 들어 있으면 곱한다.
static func multiplier(tags: Array[StringName], terrain: TerrainData) -> float:
	var result: float = 1.0
	if terrain.tag != &"" and terrain.tag in tags:
		result *= terrain.boost
	if terrain.opposite != &"" and terrain.opposite in tags:
		result *= terrain.penalty
	return result
