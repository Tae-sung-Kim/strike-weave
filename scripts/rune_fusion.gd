class_name RuneFusion
extends RefCounted
# 순수 함수: 룬 합성 조건. 재료는 보관함 개수(runes: 룬 id → 개수)에서 소비되고, 성공하면 결과 룬이 보관함에 1개 들어간다.
# 재료 개수는 레시피(count_a, count_b). 같은 룬 둘이면 개수를 합쳐서 필요하다.


## 재료 a·b로 필요한 보관 개수. 같은 룬이면 a쪽에 합친 개수가 필요하다.
static func need_a(recipe: RuneRecipe) -> int:
	return recipe.count_a + (recipe.count_b if recipe.a.id == recipe.b.id else 0)


static func need_b(recipe: RuneRecipe) -> int:
	return 0 if recipe.a.id == recipe.b.id else recipe.count_b


static func materials_ready(recipe: RuneRecipe, runes: Dictionary) -> bool:
	return runes.get(String(recipe.a.id), 0) >= need_a(recipe) and runes.get(String(recipe.b.id), 0) >= need_b(recipe)


## 합성 가능: 재료가 있고 재화가 비용 이상. 재료만 있으면 몇 번이든 한다.
static func can_fuse(currency: int, recipe: RuneRecipe, runes: Dictionary) -> bool:
	return recipe.a != null and recipe.b != null and recipe.result != null \
		and materials_ready(recipe, runes) and currency >= recipe.cost
