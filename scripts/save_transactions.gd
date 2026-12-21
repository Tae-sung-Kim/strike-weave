# 책임: 재화를 내고 굴리는 저장 거래(강화·합성·해금)와 연속 실패 보정. SaveManager.tx로 쓴다.
# 거래마다 저장에 실패하면 SaveManager.data를 되돌린다. 데이터와 저장은 SaveManager가 가진다.
extends RefCounted

var s: Node


func _init(manager: Node) -> void:
	s = manager


## 연속 실패 횟수(key = "w:무기id" 또는 "s:스킬id").
func fail_streak(key: String) -> int:
	return s.data["upgrade_fails"].get(key, 0)


## 지금 성공 확률에 더할 보정(run이 없으면 0).
func pity_bonus(key: String, run: RunData) -> float:
	return Pity.bonus(fail_streak(key), run.pity_step, run.pity_cap) if run != null else 0.0


func record_attempt(key: String, success: bool) -> void:
	if success:
		s.data["upgrade_fails"].erase(key)
	else:
		s.data["upgrade_fails"][key] = fail_streak(key) + 1


func _roller(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	return rng if rng != null else s.rng


## 재화를 내고 강화를 한 번 굴린 뒤(성공 +1, 실패 그대로, 하락 -1) 바로 저장한다. 실패가 쌓이면 다음 성공 확률이 오른다(run의 pity, 성공하면 처음으로).
## 모자라거나 최대거나 저장에 실패하면(되돌림) CANNOT. rng는 테스트용.
func try_upgrade_weapon(weapon: WeaponData, rng: RandomNumberGenerator = null, run: RunData = null) -> WeaponUpgrade.Result:
	var level: int = s.get_weapon_level(weapon)
	if not WeaponUpgrade.can_upgrade(s.get_currency(), weapon, level):
		return WeaponUpgrade.Result.CANNOT
	var key: String = "w:" + String(weapon.id)
	var result: WeaponUpgrade.Result = WeaponUpgrade.roll(weapon, level, _roller(rng), pity_bonus(key, run))
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= WeaponUpgrade.cost(weapon, level)
	record_attempt(key, result == WeaponUpgrade.Result.SUCCESS)
	s.data["weapon_levels"][String(weapon.id)] = WeaponUpgrade.next_level(level, result)
	if not s.save():
		s.data = before
		return WeaponUpgrade.Result.CANNOT
	return result


## 재화를 내고 해금한 뒤 바로 저장한다. 이미 해금·기본·모자람·저장 실패(되돌림)면 false.
func try_unlock_skill(skill: SkillData, step: float = 0.0, max_scale: float = 99.0) -> bool:
	if not SkillUnlock.can_unlock(s.get_currency(), skill, s.unlocked_skill_ids(), step, max_scale, s.stash_count("shards", skill.id)):
		return false
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= SkillUnlock.price(skill, s.unlocked_skill_ids(), step, max_scale)
	if skill.is_trophy():
		s.add_stash("shards", skill.id, -skill.trophy_shards)
	s.data["unlocked_skills"].append(String(skill.id))
	if not s.save():
		s.data = before
		return false
	return true


## 재화를 내고 조합을 한 번 굴린다(recipe.success_rate). 성공하면 결과 스킬을 영구 해금(재료는 그대로), 실패하면 재화만 잃고 바로 저장한다.
## 조합할 수 없거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_fuse(recipe: FusionRecipe, rng: RandomNumberGenerator = null, step: float = 0.0, max_scale: float = 99.0) -> Fusion.Result:
	if not SkillUnlock.can_fuse(s.get_currency(), recipe, s.unlocked_skill_ids(), step, max_scale):
		return Fusion.Result.CANNOT
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= SkillUnlock.price(recipe.result, s.unlocked_skill_ids(), step, max_scale)
	var success: bool = _roller(rng).randf() < recipe.success_rate
	if success:
		s.data["unlocked_skills"].append(String(recipe.result.id))
	if not s.save():
		s.data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


## 재화를 내고 룬 합성을 한 번 굴린다. 재료 룬은 성공·실패와 상관없이 보관함에서 사라지고, 성공하면 결과 룬이 보관함에 1개 들어간다(반복 가능).
## 조합할 수 없거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_fuse_runes(recipe: RuneRecipe, rng: RandomNumberGenerator = null) -> Fusion.Result:
	if not RuneFusion.can_fuse(s.get_currency(), recipe, s.stash_runes()):
		return Fusion.Result.CANNOT
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= recipe.cost
	s.add_stash("runes", recipe.a.id, -recipe.count_a)
	s.add_stash("runes", recipe.b.id, -recipe.count_b)
	var success: bool = _roller(rng).randf() < recipe.success_rate
	if success:
		s.add_stash("runes", recipe.result.id, 1)
	if not s.save():
		s.data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


## 재화와 스킬 조각을 내고 영구 강화를 한 번 굴린다. 성공하면 +1, 실패해도 재화·조각은 사라진다. 할 수 없거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_upgrade_skill(skill: SkillData, run: RunData, rng: RandomNumberGenerator = null) -> Fusion.Result:
	var level: int = s.get_skill_level(skill)
	if not SkillUpgrade.can_upgrade(run, s.get_currency(), s.stash_count("shards", skill.id), level):
		return Fusion.Result.CANNOT
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= SkillUpgrade.cost(run, level)
	s.add_stash("shards", skill.id, -SkillUpgrade.shards_needed(level))
	var key: String = "s:" + String(skill.id)
	var success: bool = _roller(rng).randf() < SkillUpgrade.success_rate(run, level, pity_bonus(key, run))
	record_attempt(key, success)
	if success:
		s.data["skill_levels"][String(skill.id)] = level + 1
	if not s.save():
		s.data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


## 무기 합성: 재화를 내고 합성 확률(recipe.success_rate)을 굴린다. 성공하면 결과 무기를 해금한다(재료 무기는 그대로), 실패하면 재화만 잃는다. 바로 저장한다.
## 조건 미달이거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_fuse_weapon(recipe: WeaponRecipe, rng: RandomNumberGenerator = null) -> Fusion.Result:
	if not WeaponFusion.can_fuse(s.get_currency(), recipe, s.unlocked_weapon_ids(), s.get_weapon_level(recipe.a), s.get_weapon_level(recipe.b), s.unlocked_stage(String(recipe.a.id)), s.unlocked_stage(String(recipe.b.id))):
		return Fusion.Result.CANNOT
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= recipe.cost
	var success: bool = _roller(rng).randf() < recipe.success_rate
	var start_stage: int = mini(s.unlocked_stage(String(recipe.a.id)), s.unlocked_stage(String(recipe.b.id)))
	if success:
		s.data["unlocked_weapons"].append(String(recipe.result.id))
		# 합성 무기는 재료 두 무기 중 낮은 단계에서 시작한다.
		s.data["weapon_stages"][String(recipe.result.id)] = {"unlocked": start_stage, "selected": 0}
	if not s.save():
		s.data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


## 재화를 내고 무기를 사서 바로 저장한다. 이미 있거나 모자라거나 저장 실패(되돌림)면 false.
func try_unlock_weapon(weapon: WeaponData, costs: PackedInt32Array = PackedInt32Array()) -> bool:
	var price: int = WeaponSelect.price(weapon, s.unlocked_weapon_ids(), costs)
	if not WeaponSelect.can_unlock(s.get_currency(), weapon, s.unlocked_weapon_ids(), costs):
		return false
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= price
	s.data["unlocked_weapons"].append(String(weapon.id))
	if not s.save():
		s.data = before
		return false
	return true


## worn 가운데 아직 안 산 판매 외형을 모두 사고 저장한다. 살 것이 없으면 true, 재화가 모자라거나 저장 실패(되돌림)면 false.
func try_buy_looks(worn: Array[LookData]) -> bool:
	var owned: Array = s.data["owned_looks"]
	var total: int = LookSelect.cost(worn, owned)
	if total <= 0:
		return true
	if s.get_currency() < total:
		return false
	var before: Dictionary = s.data.duplicate(true)
	s.data["currency"] -= total
	for look in worn:
		if LookSelect.for_sale(look) and not owned.has(String(look.id)):
			owned.append(String(look.id))
	if not s.save():
		s.data = before
		return false
	return true
