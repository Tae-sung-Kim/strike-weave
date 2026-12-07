class_name RuneFusion
extends RefCounted
# 순수 함수: 룬 합성 조건. 재료는 보관함 개수(runes: 룬 id → 개수)에서 소비된다. 같은 룬 둘이면 2개 필요.


static func materials_ready(recipe: RuneRecipe, runes: Dictionary) -> bool:
	var need_a: int = 2 if recipe.a.id == recipe.b.id else 1
	return runes.get(String(recipe.a.id), 0) >= need_a and runes.get(String(recipe.b.id), 0) >= 1


## 합성 가능: 재료가 있고, 결과가 아직 해금 전이고, 재화가 비용 이상.
static func can_fuse(currency: int, recipe: RuneRecipe, runes: Dictionary, unlocked_runes: Array) -> bool:
	return recipe.a != null and recipe.b != null and recipe.result != null \
		and materials_ready(recipe, runes) and not unlocked_runes.has(String(recipe.result.id)) and currency >= recipe.cost


## 해금한 합성 결과 룬들(드랍 풀에 더한다).
static func unlocked_results(recipes: Array[RuneRecipe], unlocked_runes: Array) -> Array[ElementData]:
	var out: Array[ElementData] = []
	for r in recipes:
		if r != null and r.result != null and unlocked_runes.has(String(r.result.id)):
			out.append(r.result)
	return out
