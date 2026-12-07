class_name SkillUnlock
extends RefCounted
# 순수 함수: 판 밖 스킬 해금. unlock_cost 0 = 처음부터 해금. 해금된 id 목록은 세이브에 있다.


static func is_unlocked(skill: SkillData, unlocked_ids: Array) -> bool:
	return skill.unlock_cost <= 0 or unlocked_ids.has(String(skill.id))


## 레벨업 카드에 나올 수 있는 스킬(해금된 것만, 순서 유지).
static func available(pool: Array[SkillData], unlocked_ids: Array) -> Array[SkillData]:
	var out: Array[SkillData] = []
	for s in pool:
		if s != null and is_unlocked(s, unlocked_ids):
			out.append(s)
	return out


static func can_unlock(currency: int, skill: SkillData, unlocked_ids: Array) -> bool:
	return not is_unlocked(skill, unlocked_ids) and currency >= skill.unlock_cost


## 조합표 결과 스킬들(조합으로만 해금되므로 skill_pool에는 없다).
static func fusion_results(recipes: Array[FusionRecipe]) -> Array[SkillData]:
	var out: Array[SkillData] = []
	for r in recipes:
		if r != null and r.result != null:
			out.append(r.result)
	return out


## 영구 조합 가능: 재료 둘이 해금돼 있고, 결과는 아직 아니고, 재화가 결과의 unlock_cost 이상.
static func can_fuse(currency: int, recipe: FusionRecipe, unlocked_ids: Array) -> bool:
	return recipe.a != null and recipe.b != null and recipe.result != null \
		and is_unlocked(recipe.a, unlocked_ids) and is_unlocked(recipe.b, unlocked_ids) \
		and not is_unlocked(recipe.result, unlocked_ids) and currency >= recipe.result.unlock_cost
