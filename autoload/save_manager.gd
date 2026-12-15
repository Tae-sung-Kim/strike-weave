# 책임: user://save.json 읽기/쓰기와 version 변환의 유일한 창구. 판 밖 데이터(무기 강화, 설정, 해금)만 저장한다.
# 변환·파싱은 SaveData(순수 함수). 깨진 파일은 .bad로 옮겨 남기고 새로 시작한다(덮어써서 잃지 않게).
extends Node

## 테스트에서 바꿔 쓸 수 있게 변수로 둔다.
var save_path: String = "user://save.json"
var data: Dictionary = SaveData.defaults()
## 깨진 파일을 .bad로 못 옮겼으면 이번 실행 동안 저장하지 않는다(덮어써서 잃지 않게).
var _save_blocked: bool = false
## 강화 성공 판정용.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	load_save()
	GameSettings.apply(data["settings"])


func load_save() -> void:
	data = SaveData.defaults()
	_save_blocked = false
	var path: String = save_path
	# 바꿔 넣기 도중 꺼져 본 파일이 없고 .tmp만 남았으면 그것을 읽는다.
	if not FileAccess.file_exists(path):
		path = save_path + ".tmp"
		if not FileAccess.file_exists(path):
			return
	var parsed: Variant = SaveData.parse(FileAccess.get_file_as_string(path))
	if parsed == null:
		push_warning("세이브 파일이 깨져 %s.bad로 옮기고 새로 시작한다" % path)
		if DirAccess.rename_absolute(path, save_path + ".bad") != OK:
			push_error("깨진 세이브를 옮기지 못해 이번 실행 동안 저장하지 않는다: %s" % path)
			_save_blocked = true
		return
	data = SaveData.migrate(parsed)


## 임시 파일에 다 쓴 뒤 바꿔 넣는다. 쓰는 도중에 꺼져도 원래 파일은 남는다. 실패하면 false.
func save() -> bool:
	if _save_blocked:
		return false
	var tmp: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("세이브 쓰기 실패: %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(SaveData.stringify(data))
	file.close()
	var err: Error = DirAccess.rename_absolute(tmp, save_path)
	if err != OK:
		push_error("세이브 바꿔 넣기 실패: %s" % error_string(err))
		return false
	return true


## 저장된 강화 단계(없으면 0). 최대 단계를 넘는 값(손으로 고친 파일, 최대가 줄어든 경우)은 최대로 자른다.
func get_weapon_level(weapon: WeaponData) -> int:
	return mini(data["weapon_levels"].get(String(weapon.id), 0), weapon.max_level)


## 재화를 내고 강화를 한 번 굴린 뒤(성공 +1, 실패 그대로, 하락 -1) 바로 저장한다. 실패가 쌓이면 다음 성공 확률이 오른다(run의 pity, 성공하면 처음으로).
## 모자라거나 최대거나 저장에 실패하면(되돌림) CANNOT. rng는 테스트용.
func try_upgrade_weapon(weapon: WeaponData, rng: RandomNumberGenerator = null, run: RunData = null) -> WeaponUpgrade.Result:
	var level: int = get_weapon_level(weapon)
	if not WeaponUpgrade.can_upgrade(get_currency(), weapon, level):
		return WeaponUpgrade.Result.CANNOT
	var key: String = "w:" + String(weapon.id)
	var result: WeaponUpgrade.Result = WeaponUpgrade.roll(weapon, level, rng if rng != null else _rng, pity_bonus(key, run))
	var before: Dictionary = data.duplicate(true)
	data["currency"] -= WeaponUpgrade.cost(weapon, level)
	_record_attempt(key, result == WeaponUpgrade.Result.SUCCESS)
	data["weapon_levels"][String(weapon.id)] = WeaponUpgrade.next_level(level, result)
	if not save():
		data = before
		return WeaponUpgrade.Result.CANNOT
	return result



## 연속 실패 횟수(key = "w:무기id" 또는 "s:스킬id").
func fail_streak(key: String) -> int:
	return data["upgrade_fails"].get(key, 0)


## 지금 성공 확률에 더할 보정(run이 없으면 0).
func pity_bonus(key: String, run: RunData) -> float:
	return Pity.bonus(fail_streak(key), run.pity_step, run.pity_cap) if run != null else 0.0


func _record_attempt(key: String, success: bool) -> void:
	if success:
		data["upgrade_fails"].erase(key)
	else:
		data["upgrade_fails"][key] = fail_streak(key) + 1

## 복사본(바꿔도 세이브에 안 들어감). 해금은 try_unlock_skill로만.
func unlocked_skill_ids() -> Array:
	return data["unlocked_skills"].duplicate()


## 재화를 내고 해금한 뒤 바로 저장한다. 이미 해금·기본·모자람·저장 실패(되돌림)면 false.
func try_unlock_skill(skill: SkillData, step: float = 0.0, max_scale: float = 99.0) -> bool:
	if not SkillUnlock.can_unlock(get_currency(), skill, unlocked_skill_ids(), step, max_scale):
		return false
	var before: Dictionary = data.duplicate(true)
	data["currency"] -= SkillUnlock.price(skill, unlocked_skill_ids(), step, max_scale)
	data["unlocked_skills"].append(String(skill.id))
	if not save():
		data = before
		return false
	return true


## 재화를 내고 조합을 한 번 굴린다(recipe.success_rate). 성공하면 결과 스킬을 영구 해금(재료는 그대로), 실패하면 재화만 잃고 바로 저장한다.
## 조합할 수 없거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_fuse(recipe: FusionRecipe, rng: RandomNumberGenerator = null, step: float = 0.0, max_scale: float = 99.0) -> Fusion.Result:
	if not SkillUnlock.can_fuse(get_currency(), recipe, unlocked_skill_ids(), step, max_scale):
		return Fusion.Result.CANNOT
	var before: Dictionary = data.duplicate(true)
	data["currency"] -= SkillUnlock.price(recipe.result, unlocked_skill_ids(), step, max_scale)
	var success: bool = (rng if rng != null else _rng).randf() < recipe.success_rate
	if success:
		data["unlocked_skills"].append(String(recipe.result.id))
	if not save():
		data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


## 보관함 개수. kind = "runes"(룬 id) 또는 "shards"(스킬 id).
func stash_count(kind: String, id: StringName) -> int:
	return data["stash"][kind].get(String(id), 0)


func stash_runes() -> Dictionary:
	return data["stash"]["runes"].duplicate()



## 이번 판에 줍은 아이템을 보관함에 넣는다: 룬은 룬 개수, 스킬은 스킬 조각 개수. 저장은 부르는 쪽이 한다.
func add_drops(items: Array) -> void:
	for item in items:
		if item is ElementData:
			_add_stash("runes", (item as ElementData).id, 1)
		elif item is SkillData:
			_add_stash("shards", (item as SkillData).id, 1)
		elif item is AccessoryData:
			AccessoryBonus.gain(data["accessories"], data["equipped_accessories"], item as AccessoryData)


func _add_stash(kind: String, id: StringName, amount: int) -> void:
	var counts: Dictionary = data["stash"][kind]
	var total: int = counts.get(String(id), 0) + amount
	if total > 0:
		counts[String(id)] = total
	else:
		counts.erase(String(id))


## 재화를 내고 룬 합성을 한 번 굴린다. 재료 룬은 성공·실패와 상관없이 보관함에서 사라지고, 성공하면 결과 룬이 보관함에 1개 들어간다(반복 가능).
## 조합할 수 없거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_fuse_runes(recipe: RuneRecipe, rng: RandomNumberGenerator = null) -> Fusion.Result:
	if not RuneFusion.can_fuse(get_currency(), recipe, stash_runes()):
		return Fusion.Result.CANNOT
	var before: Dictionary = data.duplicate(true)
	data["currency"] -= recipe.cost
	_add_stash("runes", recipe.a.id, -recipe.count_a)
	_add_stash("runes", recipe.b.id, -recipe.count_b)
	var success: bool = (rng if rng != null else _rng).randf() < recipe.success_rate
	if success:
		_add_stash("runes", recipe.result.id, 1)
	if not save():
		data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


func get_skill_level(skill: SkillData) -> int:
	return data["skill_levels"].get(String(skill.id), 0)


## 스킬 옵션 칸 slot(0부터)의 옵션 id(없으면 빈 글자). 0번 칸은 스킬 id, 그 뒤 칸은 "id#칸 번호"로 저장한다(세이브 버전 변경 없음). 칸은 영구 강화가 RunData.option_unlock_levels[slot] 이상일 때만 적용된다.
func get_skill_option(skill: SkillData, slot: int = 0) -> StringName:
	return StringName(data["skill_options"].get(_option_key(skill, slot), ""))


## 모든 칸의 옵션 id(slots개).
func get_skill_options(skill: SkillData, slots: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in slots:
		out.append(get_skill_option(skill, i))
	return out


func _option_key(skill: SkillData, slot: int) -> String:
	return String(skill.id) if slot == 0 else "%s#%d" % [skill.id, slot]


## 옵션을 고른다(빈 id = 해제). 그 스킬이 가진 옵션이 아니면 false. 저장은 부르는 쪽.
func set_skill_option(skill: SkillData, option_id: StringName, slot: int = 0) -> bool:
	if option_id == &"":
		data["skill_options"].erase(_option_key(skill, slot))
		return true
	for o in skill.options:
		if o != null and o.id == option_id:
			data["skill_options"][_option_key(skill, slot)] = String(option_id)
			return true
	return false


## 재화와 스킬 조각을 내고 영구 강화를 한 번 굴린다. 성공하면 +1, 실패해도 재화·조각은 사라진다. 할 수 없거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_upgrade_skill(skill: SkillData, run: RunData, rng: RandomNumberGenerator = null) -> Fusion.Result:
	var level: int = get_skill_level(skill)
	if not SkillUpgrade.can_upgrade(run, get_currency(), stash_count("shards", skill.id), level):
		return Fusion.Result.CANNOT
	var before: Dictionary = data.duplicate(true)
	data["currency"] -= SkillUpgrade.cost(run, level)
	_add_stash("shards", skill.id, -SkillUpgrade.shards_needed(level))
	var key: String = "s:" + String(skill.id)
	var success: bool = (rng if rng != null else _rng).randf() < SkillUpgrade.success_rate(run, level, pity_bonus(key, run))
	_record_attempt(key, success)
	if success:
		data["skill_levels"][String(skill.id)] = level + 1
	if not save():
		data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


## 영구 스킬 칸 장착(칸마다 {"skill", "rune"} id). 지금 쓰는 무기의 칸. 복사본.
func get_loadout() -> Array:
	return data["loadouts"].get(_loadout_key(), []).duplicate(true)


## 무기마다 칸을 따로 저장하는 키(쓰는 무기 id, 비면 기본 무기).
func _loadout_key() -> String:
	var id: String = data["selected_weapon"]
	return id if id != "" else "default"


## 장착을 바꾸고 바로 저장한다(지금 쓰는 무기의 칸). 저장 실패면 되돌리고 false.
func set_loadout(entries: Array) -> bool:
	var before: Dictionary = data["loadouts"].duplicate(true)
	data["loadouts"][_loadout_key()] = entries.duplicate(true)
	if not save():
		data["loadouts"] = before
		return false
	return true


func get_unlocked_tier() -> int:
	return data["unlocked_tier"]


func get_selected_tier() -> int:
	return mini(data["selected_tier"], data["unlocked_tier"])


## 열린 단계 안에서 고른다(저장은 부르는 쪽이 save()로).
func set_selected_tier(tier: int) -> void:
	data["selected_tier"] = clampi(tier, 0, data["unlocked_tier"])


## 판이 끝났을 때: 승리로 가장 높은 열린 단계를 깼으면 다음 단계를 연다(저장은 부르는 쪽). count = 단계 수.
func record_run_tier(played: int, count: int, victory: bool) -> void:
	data["unlocked_tier"] = Difficulty.unlocked_after(data["unlocked_tier"], played, count, victory)


## 무기 합성: 재화를 내고 합성 확률(recipe.success_rate)을 굴린다. 성공하면 결과 무기를 해금한다(재료 무기는 그대로), 실패하면 재화만 잃는다. 바로 저장한다.
## 조건 미달이거나 저장 실패(되돌림)면 CANNOT. rng는 테스트용.
func try_fuse_weapon(recipe: WeaponRecipe, rng: RandomNumberGenerator = null) -> Fusion.Result:
	if not WeaponFusion.can_fuse(get_currency(), recipe, unlocked_weapon_ids(), get_weapon_level(recipe.a), get_weapon_level(recipe.b), unlocked_stage(String(recipe.a.id)), unlocked_stage(String(recipe.b.id))):
		return Fusion.Result.CANNOT
	var before: Dictionary = data.duplicate(true)
	data["currency"] -= recipe.cost
	var success: bool = (rng if rng != null else _rng).randf() < recipe.success_rate
	var start_stage: int = mini(unlocked_stage(String(recipe.a.id)), unlocked_stage(String(recipe.b.id)))
	if success:
		data["unlocked_weapons"].append(String(recipe.result.id))
		# 합성 무기는 재료 두 무기 중 낮은 단계에서 시작한다.
		data["weapon_stages"][String(recipe.result.id)] = {"unlocked": start_stage, "selected": 0}
	if not save():
		data = before
		return Fusion.Result.CANNOT
	return Fusion.Result.SUCCESS if success else Fusion.Result.FAIL


func unlocked_weapon_ids() -> Array:
	return data["unlocked_weapons"].duplicate()


## 재화를 내고 무기를 사서 바로 저장한다. 이미 있거나 모자라거나 저장 실패(되돌림)면 false.
func try_unlock_weapon(weapon: WeaponData, costs: PackedInt32Array = PackedInt32Array()) -> bool:
	var price: int = WeaponSelect.price(weapon, unlocked_weapon_ids(), costs)
	if not WeaponSelect.can_unlock(get_currency(), weapon, unlocked_weapon_ids(), costs):
		return false
	var before: Dictionary = data.duplicate(true)
	data["currency"] -= price
	data["unlocked_weapons"].append(String(weapon.id))
	if not save():
		data = before
		return false
	return true


func get_selected_weapon_id() -> String:
	return data["selected_weapon"]


## 쓸 무기를 정하고 바로 저장한다(해금하지 않은 무기는 거부). 저장 실패(되돌림)면 false.
func set_selected_weapon(weapon: WeaponData) -> bool:
	if not WeaponSelect.is_unlocked(weapon, unlocked_weapon_ids()):
		return false
	var before: String = data["selected_weapon"]
	data["selected_weapon"] = String(weapon.id)
	if not save():
		data["selected_weapon"] = before
		return false
	return true


## 고른 외형(부위 키 gender·hair·accessory → id). 빈 값은 그 부위 첫 항목.
func get_selected_look() -> Dictionary:
	return data["selected_look"]


func get_selected_look_id(slot: LookData.Slot) -> String:
	return String(data["selected_look"].get(LookSelect.KEYS[slot], ""))


## 고른 외형을 바로 저장한다. 저장 실패(되돌림)면 false.
func set_selected_look(look: LookData) -> bool:
	var before: Dictionary = data["selected_look"].duplicate()
	data["selected_look"][LookSelect.KEYS[look.slot]] = String(look.id)
	if not save():
		data["selected_look"] = before
		return false
	return true


## 설정 값(SaveData.DEFAULT_SETTINGS의 키).
func get_setting(key: String) -> Variant:
	return data["settings"][key]


## 바꾸고 바로 적용한다. 저장은 부르는 쪽(설정 창을 닫을 때)이 save()로.
func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	GameSettings.apply(data["settings"])


func get_currency() -> int:
	return data["currency"]


func add_currency(amount: int) -> void:
	data["currency"] = maxi(0, data["currency"] + amount)


## 장착과 룬 보관 개수를 한 번에 바꾸고 저장한다(룬을 박거나 부술 때). 저장 실패면 되돌리고 false.
func set_loadout_and_runes(entries: Array, runes: Dictionary) -> bool:
	var before: Dictionary = data.duplicate(true)
	data["loadouts"][_loadout_key()] = entries.duplicate(true)
	data["stash"]["runes"] = runes.duplicate()
	if not save():
		data = before
		return false
	return true


## 무기별 단계 진행(StageProgress). id = 무기 id 문자열.
func unlocked_stage(id: String) -> int:
	return StageProgress.unlocked(data["weapon_stages"], id)


func selected_stage(id: String) -> int:
	return StageProgress.selected(data["weapon_stages"], id)


## 처음 쓰는 무기의 시작 단계를 정해 둔다(저장은 부르는 쪽).
func begin_weapon_stage(id: String) -> void:
	StageProgress.ensure(data["weapon_stages"], id)


## 시작 단계를 고른다(1~열린 단계). 저장은 부르는 쪽.
func set_selected_stage(id: String, stage: int) -> void:
	StageProgress.select(data["weapon_stages"], id, stage)


## 단계를 클리어했다고 기록하고 바로 저장한다. 처음 깬 단계(다음 단계가 열림)면 true.
func record_stage_clear(id: String, stage: int) -> bool:
	var first: bool = StageProgress.record_clear(data["weapon_stages"], id, stage)
	if first:
		save()
	return first


## 모든 무기 중 가장 깊이 클리어한 단계(메인 화면 기록).
func best_stage_cleared() -> int:
	return StageProgress.best_cleared(data["weapon_stages"])


## 장신구: 보유 레벨({id: 레벨})과 장착({부위 키: id}). 얻기는 add_drops, 장착 변경은 set_equipped_accessory.
func get_accessory_levels() -> Dictionary:
	return data["accessories"]


func get_equipped_accessories() -> Dictionary:
	return data["equipped_accessories"]


## 부위에 보유한 장신구를 장착한다(저장은 부르는 쪽). 안 가진 장신구면 false.
func set_equipped_accessory(acc: AccessoryData) -> bool:
	if not data["accessories"].has(String(acc.id)):
		return false
	data["equipped_accessories"][AccessoryBonus.slot_key(acc.slot)] = String(acc.id)
	return true


## 부위(AccessoryBonus.KEYS의 키)의 장착을 푼다(저장은 부르는 쪽).
func clear_equipped_accessory(slot_key: String) -> void:
	data["equipped_accessories"].erase(slot_key)


## 모드의 판 기록 목록(위에서 아래 순서, 복사본).
func records(mode: String) -> Array:
	return data["records"].get(mode, []).duplicate(true)


## 판 기록을 넣고(상위에 못 들면 버림) 순위를 돌려준다(0 = 1등, -1 = 못 들었음). 저장은 부르는 쪽이 save()로.
func add_record(mode: String, entry: Dictionary) -> int:
	var result: Dictionary = RunRecords.insert(records(mode), entry)
	data["records"][mode] = result["list"]
	return result["rank"]
