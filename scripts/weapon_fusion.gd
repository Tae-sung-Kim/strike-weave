class_name WeaponFusion
extends RefCounted
# 순수 함수: 무기 합성 조건. 재료 무기는 남고 재화만 든다. 결과 무기를 재료로 쓰는 레시피는 만들 수 없다(1단계만).


## 이 무기를 만드는 레시피(없으면 null).
static func find_for(recipes: Array[WeaponRecipe], weapon: WeaponData) -> WeaponRecipe:
	for r in recipes:
		if r != null and r.result == weapon:
			return r
	return null


## 결과 무기가 다른 레시피의 재료이면 true(1단계 규칙 위반, 데이터 점검용).
static func result_is_ingredient(recipes: Array[WeaponRecipe]) -> bool:
	for r in recipes:
		for other in recipes:
			if other.a == r.result or other.b == r.result:
				return true
	return false


## 합성 가능: 아직 없는 결과 무기, 재료 둘을 가졌고 둘 다 min_level 이상, 재화가 비용 이상.
static func can_fuse(currency: int, recipe: WeaponRecipe, unlocked_ids: Array, level_a: int, level_b: int, stage_a: int, stage_b: int) -> bool:
	return recipe.a != null and recipe.b != null and recipe.result != null \
		and not WeaponSelect.is_unlocked(recipe.result, unlocked_ids) \
		and WeaponSelect.is_unlocked(recipe.a, unlocked_ids) and WeaponSelect.is_unlocked(recipe.b, unlocked_ids) \
		and level_a >= recipe.min_level and level_b >= recipe.min_level \
		and StageProgress.cleared(stage_a) >= recipe.min_stage and StageProgress.cleared(stage_b) >= recipe.min_stage and currency >= recipe.cost
