class_name Fusion
extends RefCounted
# 순수 함수: 스킬 조합표 찾기. Result = 조합 한 번의 결과. 칸의 스킬은 복사본이라 id로 비교한다. 순서 무관(a + b = b + a).


enum Result { CANNOT, SUCCESS, FAIL }


## 두 스킬의 조합 결과. 없으면 null.
static func find(x: SkillData, y: SkillData, recipes: Array[FusionRecipe]) -> SkillData:
	if x == null or y == null:
		return null
	for r in recipes:
		if r == null or r.a == null or r.b == null:
			continue
		if (r.a.id == x.id and r.b.id == y.id) or (r.a.id == y.id and r.b.id == x.id):
			return r.result
	return null
