class_name Fusion
extends RefCounted
# 순수 함수: 스킬 조합표 찾기. 칸의 스킬은 복사본이라 id로 비교한다. 순서 무관(a + b = b + a).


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


## 가진 스킬 중 조합할 수 있는 짝이 하나라도 있는가(정비 화면을 열지 정할 때).
static func any_possible(skills: Array[SkillData], recipes: Array[FusionRecipe]) -> bool:
	for i in skills.size():
		for j in range(i + 1, skills.size()):
			if find(skills[i], skills[j], recipes) != null:
				return true
	return false
