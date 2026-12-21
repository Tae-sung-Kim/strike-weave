class_name SkillUnlock
extends RefCounted
# 순수 함수: 판 밖 스킬 해금. unlock_cost 0 = 처음부터 해금. 해금된 id 목록은 세이브에 있다.


static func is_unlocked(skill: SkillData, unlocked_ids: Array) -> bool:
	if skill.is_trophy():
		return unlocked_ids.has(String(skill.id))
	return skill.unlock_cost <= 0 or unlocked_ids.has(String(skill.id))


## 드랍에 나올 수 있는 스킬(해금된 것만, 순서 유지).
static func available(pool: Array[SkillData], unlocked_ids: Array) -> Array[SkillData]:
	var out: Array[SkillData] = []
	for s in pool:
		if s != null and is_unlocked(s, unlocked_ids):
			out.append(s)
	return out


## 해금 가격 = 기본 비용 × min(1 + step × 이미 해금한 스킬 수, max_scale), 10 단위로 반올림. step 0이면 기본 비용 그대로. 많이 모을수록 비싸지지만 max_scale배를 넘지 않는다.
static func price(skill: SkillData, unlocked_ids: Array, step: float = 0.0, max_scale: float = 99.0) -> int:
	if step <= 0.0:
		return skill.unlock_cost
	return roundi(skill.unlock_cost * minf(1.0 + step * unlocked_ids.size(), max_scale) / 10.0) * 10

## 전리품 스킬: 조각만으로 열리는 것(unlock_cost 0)은 살 수 없고, 고유 속성 스킬(needs_payment)은 조각 shards가 다 모였을 때 재화로 연다.
static func can_unlock(currency: int, skill: SkillData, unlocked_ids: Array, step: float = 0.0, max_scale: float = 99.0, shards: int = 0) -> bool:
	if skill.is_trophy() and (not skill.needs_payment() or shards < skill.trophy_shards):
		return false
	return not is_unlocked(skill, unlocked_ids) and currency >= price(skill, unlocked_ids, step, max_scale)


## 조합표 결과 스킬들(조합으로만 해금되므로 skill_pool에는 없다).
static func fusion_results(recipes: Array[FusionRecipe]) -> Array[SkillData]:
	var out: Array[SkillData] = []
	for r in recipes:
		if r != null and r.result != null:
			out.append(r.result)
	return out


## 영구 조합 가능: 결과가 아직 해금 전이고 재화가 결과의 unlock_cost 이상. 재료가 해금됐는지는 고르는 쪽이 본다(is_unlocked).
static func can_fuse(currency: int, recipe: FusionRecipe, unlocked_ids: Array, step: float = 0.0, max_scale: float = 99.0) -> bool:
	return recipe.result != null and not is_unlocked(recipe.result, unlocked_ids) and currency >= price(recipe.result, unlocked_ids, step, max_scale)
