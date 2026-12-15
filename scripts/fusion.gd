class_name Fusion
extends RefCounted
# 순수 함수: 스킬 조합 규칙 찾기. Result = 조합 한 번의 결과. 칸의 스킬은 복사본이라 id로 비교한다.
# 규칙은 태그로 맞춘다(순서 무관). 같은 스킬 둘, 조합 결과 스킬이 재료면 안 된다. 여러 규칙이 맞으면 표의 앞쪽이 이긴다.


enum Result { CANNOT, SUCCESS, FAIL }


## 두 스킬에 맞는 조합 규칙. 없으면 null.
static func find(x: SkillData, y: SkillData, recipes: Array[FusionRecipe]) -> FusionRecipe:
	if x == null or y == null or x.id == y.id:
		return null
	for r in recipes:
		if r != null and r.result != null and (r.result.id == x.id or r.result.id == y.id):
			return null
	for r in recipes:
		if r == null or r.result == null:
			continue
		if (x.tags.has(r.tag_a) and y.tags.has(r.tag_b)) or (y.tags.has(r.tag_a) and x.tags.has(r.tag_b)):
			return r
	return null


## recipes 중 이 무기로 쓸 수 있는 결과를 내는 규칙만(무기마다 조합 스킬이 따로라서, 다른 무기의 규칙이 끼어들지 않게).
static func for_weapon(recipes: Array[FusionRecipe], weapon_type: WeaponData.WeaponType) -> Array[FusionRecipe]:
	var out: Array[FusionRecipe] = []
	for r in recipes:
		if r != null and r.result != null and r.result.usable_with(weapon_type):
			out.append(r)
	return out
