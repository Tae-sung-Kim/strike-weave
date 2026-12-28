# 책임: 세이브 읽기/쓰기와 version 변환의 유일한 창구. 판 밖 데이터(무기 강화, 설정, 해금)만 저장한다.
# 파일은 Godot 내장 암호화(AES-256, 내용 검사 포함)로 쓴다: 메모장으로 고칠 수 없고, 고치면 열리지 않는다. 키가 게임 안에 있어 완벽한 보호는 아니다(손쉬운 수정 막기).
# 저장할 때마다 직전 정상본을 .bak으로 남긴다. 본 파일이 안 열리면 .bad로 옮기고 .tmp → .bak 순으로 복구, 없으면 새로 시작한다.
# 디버그 실행(에디터 F5)에서는 평문 사본 user://save.json도 같이 쓰고, 그것이 암호화 본보다 새로우면(손으로 고쳤으면) 그것을 읽는다. 내보낸 게임은 평문을 읽지도 쓰지도 않는다.
# 변환·파싱은 SaveData(순수 함수).
extends Node

const SaveTx = preload("res://scripts/save_transactions.gd")

## 테스트에서 바꿔 쓸 수 있게 변수로 둔다.
const MAIN_PATH: String = "user://save.dat"
const DEBUG_PLAIN_PATH: String = "user://save.json"
## 암호화 키. 비밀이 아니라 손쉬운 수정을 막는 용도(바꾸면 기존 세이브가 안 열린다).
const CRYPT_KEY: String = "sw-local-save-7f3a91c2"
var save_path: String = MAIN_PATH
## 테스트용: 기본 경로가 아니어도 .bak을 남긴다(평소에는 기본 경로만 남겨 테스트 파일이 쌓이지 않게).
var backup_any_path: bool = false
var data: Dictionary = SaveData.defaults()
## 깨진 파일을 .bad로 못 옮겼으면 이번 실행 동안 저장하지 않는다(덮어써서 잃지 않게).
var _save_blocked: bool = false
## 강화 성공 판정용.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 재화를 내는 거래(강화·합성·해금).
var tx: SaveTx = SaveTx.new(self)
var acc: SaveAccessories = SaveAccessories.new(self)


var _filter: ColorblindFilter = ColorblindFilter.new()


func _ready() -> void:
	load_save()
	add_child(_filter)
	_filter.set_mode(data["settings"]["colorblind"])
	GameSettings.apply(data["settings"])


func load_save() -> void:
	data = SaveData.defaults()
	_save_blocked = false
	if _plain_newer():
		var plain: Variant = SaveData.parse(FileAccess.get_file_as_string(DEBUG_PLAIN_PATH))
		if plain != null:
			data = SaveData.migrate(plain)
			return
		push_warning("평문 세이브(디버그)가 깨져 암호화 세이브를 읽는다")
	if FileAccess.file_exists(save_path):
		var parsed: Variant = SaveData.parse(read_encrypted(save_path))
		if parsed != null:
			data = SaveData.migrate(parsed)
			return
		push_warning("세이브 파일이 깨졌거나 고쳐져 %s.bad로 옮긴다" % save_path)
		if DirAccess.rename_absolute(save_path, save_path + ".bad") != OK:
			push_error("깨진 세이브를 옮기지 못해 이번 실행 동안 저장하지 않는다: %s" % save_path)
			_save_blocked = true
			return
	# 바꿔 넣기 도중 꺼졌으면 .tmp, 본 파일이 깨졌으면 직전 정상본 .bak으로 복구한다.
	for path in [save_path + ".tmp", save_path + ".bak"]:
		if FileAccess.file_exists(path):
			var backup: Variant = SaveData.parse(read_encrypted(path))
			if backup != null:
				data = SaveData.migrate(backup)
				return


## 암호화 파일을 글자로 읽는다. 키가 틀리거나 내용이 고쳐졌으면 "".
func read_encrypted(path: String) -> String:
	# 암호화 파일 머리말(GDEC)이 없으면(평문·빈 파일) 엔진 오류를 내지 않고 바로 깨진 것으로 본다.
	var head: FileAccess = FileAccess.open(path, FileAccess.READ)
	if head == null or head.get_buffer(4) != "GDEC".to_ascii_buffer():
		return ""
	head.close()
	var file: FileAccess = FileAccess.open_encrypted_with_pass(path, FileAccess.READ, CRYPT_KEY)
	if file == null:
		return ""
	var text: String = file.get_as_text()
	file.close()
	return text


## 디버그 실행이고 기본 경로이며, 평문 사본이 암호화 본보다 새롭거나 암호화 본이 없다.
func _plain_newer() -> bool:
	if not _plain_copy() or not FileAccess.file_exists(DEBUG_PLAIN_PATH):
		return false
	return not FileAccess.file_exists(save_path) or FileAccess.get_modified_time(DEBUG_PLAIN_PATH) > FileAccess.get_modified_time(save_path)


func _plain_copy() -> bool:
	return OS.is_debug_build() and save_path == MAIN_PATH


## 저장한다. 실패하면 false를 돌려주고 화면에 알리게 한다(Events.save_failed).
func save() -> bool:
	# 헤드리스(GUT·검증)는 진짜 세이브를 쓰지 않는다(테스트가 사용자 세이브를 덮어쓴 2026-12-21 사고).
	if DisplayServer.get_name() == "headless" and save_path == MAIN_PATH:
		return false
	if _write():
		return true
	Events.save_failed.emit()
	return false


## 임시 파일에 다 쓴 뒤 바꿔 넣는다(직전 본은 .bak). 쓰는 도중에 꺼져도 원래 파일은 남는다. 실패하면 false.
func _write() -> bool:
	if _save_blocked:
		return false
	var tmp: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open_encrypted_with_pass(tmp, FileAccess.WRITE, CRYPT_KEY)
	if file == null:
		push_error("세이브 쓰기 실패: %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	var text: String = SaveData.stringify(data)
	file.store_string(text)
	file.close()
	# 디스크가 꽉 차면 잘린 채 써질 수 있다. 다시 읽어 같을 때만 정상본과 바꾼다.
	if read_encrypted(tmp) != text:
		push_error("세이브가 끝까지 써지지 않아 바꾸지 않는다: %s" % tmp)
		return false
	if FileAccess.file_exists(save_path) and (backup_any_path or save_path == MAIN_PATH):
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	var err: Error = DirAccess.rename_absolute(tmp, save_path)
	if err != OK:
		push_error("세이브 바꿔 넣기 실패: %s" % error_string(err))
		return false
	if _plain_copy():
		var plain: FileAccess = FileAccess.open(DEBUG_PLAIN_PATH, FileAccess.WRITE)
		if plain != null:
			plain.store_string(text)
			plain.close()
	return true


## 저장된 강화 단계(없으면 0). 최대 단계를 넘는 값(손으로 고친 파일, 최대가 줄어든 경우)은 최대로 자른다.
func get_weapon_level(weapon: WeaponData) -> int:
	return mini(data["weapon_levels"].get(String(weapon.id), 0), weapon.max_level)


## 복사본(바꿔도 세이브에 안 들어감). 해금은 tx.try_unlock_skill로만.
func unlocked_skill_ids() -> Array:
	return data["unlocked_skills"].duplicate()


## 보관함 개수. kind = "runes"(룬 id) 또는 "shards"(스킬 id).
func stash_count(kind: String, id: StringName) -> int:
	return data["stash"][kind].get(String(id), 0)


func stash_runes() -> Dictionary:
	return data["stash"]["runes"].duplicate()

## 이번 판에 줍은 아이템을 보관함에 넣는다: 룬은 룬 개수, 스킬은 스킬 조각 개수. 저장은 부르는 쪽이 한다.
func add_drops(items: Array) -> void:
	for item in items:
		if item is ElementData:
			add_stash("runes", (item as ElementData).id, 1)
		elif item is SkillData:
			add_stash("shards", (item as SkillData).id, 1)
			_unlock_trophy(item as SkillData)
		elif item is AccessoryData:
			acc.gain(item as AccessoryData)


## 보스 전리품 스킬: 조각이 다 모이면 그만큼 쓰고 해금한다(이미 해금됐으면 조각은 강화용으로 남는다).
func _unlock_trophy(skill: SkillData) -> void:
	if not skill.is_trophy() or skill.needs_payment() or data["unlocked_skills"].has(String(skill.id)):
		return
	if stash_count("shards", skill.id) >= skill.trophy_shards:
		add_stash("shards", skill.id, -skill.trophy_shards)
		data["unlocked_skills"].append(String(skill.id))


func add_stash(kind: String, id: StringName, amount: int) -> void:
	var counts: Dictionary = data["stash"][kind]
	var total: int = mini(counts.get(String(id), 0) + amount, SaveData.MAX_VALUE)
	if total > 0:
		counts[String(id)] = total
	else:
		counts.erase(String(id))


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


## 영구 스킬 칸 장착(칸마다 {"skill", "rune"} id). 지금 쓰는 무기의 칸. 복사본.
func get_loadout() -> Array:
	return data["loadouts"].get(_loadout_key(), []).duplicate(true)


## 무기마다 칸을 따로 저장하는 키(쓰는 무기 id, 비면 기본 무기).
func _loadout_key() -> String:
	var id: String = data["selected_weapon"]
	return id if id != "" else "default"


## 시련·각성 단계. 모드가 자기 단계 수(GameMode.tier_count)를 가지면 모드별로 따로(mode_tiers[모드 이름] = {"unlocked", "selected"}), 아니면 공용(unlocked_tier·selected_tier).
func _tiers(mode: GameMode) -> Dictionary:
	if mode == null or mode.tier_count <= 0:
		return data
	var all: Dictionary = data["mode_tiers"]
	if not all.has(mode.display_name):
		all[mode.display_name] = {"unlocked_tier": 0, "selected_tier": 0}
	return all[mode.display_name]


func get_unlocked_tier(mode: GameMode = null) -> int:
	return _tiers(mode)["unlocked_tier"]


func get_selected_tier(mode: GameMode = null) -> int:
	var t: Dictionary = _tiers(mode)
	return mini(t["selected_tier"], t["unlocked_tier"])


## 열린 단계 안에서 고른다(저장은 부르는 쪽이 save()로).
func set_selected_tier(tier: int, mode: GameMode = null) -> void:
	var t: Dictionary = _tiers(mode)
	t["selected_tier"] = clampi(tier, 0, t["unlocked_tier"])


## 판이 끝났을 때: 승리로 가장 높은 열린 단계를 깼으면 다음 단계를 연다(저장은 부르는 쪽). count = 단계 수.
func record_run_tier(played: int, count: int, victory: bool, mode: GameMode = null) -> void:
	var t: Dictionary = _tiers(mode)
	t["unlocked_tier"] = Difficulty.unlocked_after(t["unlocked_tier"], played, count, victory)


func unlocked_weapon_ids() -> Array:
	return data["unlocked_weapons"].duplicate()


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


## 재화로 산 외형 id(복사본).
func owned_look_ids() -> Array:
	return data["owned_looks"].duplicate()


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
	_filter.set_mode(data["settings"]["colorblind"])


func get_currency() -> int:
	return data["currency"]


func add_currency(amount: int) -> void:
	data["currency"] = clampi(data["currency"] + amount, 0, SaveData.MAX_VALUE)
	# 업적: 지금까지 번 재화(쓴 것은 빼지 않는다).
	if amount > 0:
		var st: Dictionary = data["achievements"]["stats"]
		st[AchievementRules.EARNED] = float(st.get(AchievementRules.EARNED, 0.0)) + amount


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


## 장신구 낱개 배열(AccessoryItems 형식)과 장착({부위 키: uid}). 얻기·장착·판매·조합은 acc(SaveAccessories).
func get_accessory_items() -> Array:
	return data["accessories"]


func get_equipped_accessories() -> Dictionary:
	return data["equipped_accessories"]


## 모드의 판 기록 목록(위에서 아래 순서, 복사본).
func records(mode: String) -> Array:
	return data["records"].get(mode, []).duplicate(true)


## 단계 기록을 넣고(RunRecords.upsert) 그 결과 {list, changed, replaced}를 돌려준다. 저장은 부르는 쪽이 save()로.
func add_record(mode: String, entry: Dictionary) -> Dictionary:
	var result: Dictionary = RunRecords.upsert(records(mode), entry)
	data["records"][mode] = result["list"]
	return result
