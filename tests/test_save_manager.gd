extends GutTest
# SaveManager 파일 안전장치: 깨진 파일 → .bad, .tmp만 남았을 때 복구, 저장 실패 시 되돌림. 임시 경로만 쓴다.

const PATH: String = "user://zz_test_save.json"

var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data.duplicate(true)
	SaveManager.save_path = PATH
	_clean()


func after_each() -> void:
	_clean()
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data
	SaveManager._save_blocked = false
	SaveManager.backup_any_path = false

func _clean() -> void:
	for p in [PATH, PATH + ".tmp", PATH + ".bad", PATH + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _write(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _write_encrypted(path: String, text: String) -> void:
	var f: FileAccess = FileAccess.open_encrypted_with_pass(path, FileAccess.WRITE, SaveManager.CRYPT_KEY)
	f.store_string(text)
	f.close()


func test_save_then_load_roundtrip() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(42)
	assert_true(SaveManager.save())
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "바꿔 넣은 뒤 .tmp는 남지 않음")
	SaveManager.data = SaveData.defaults()
	SaveManager.load_save()
	assert_eq(SaveManager.get_currency(), 42)


func test_broken_file_moves_to_bad() -> void:
	_write(PATH, "{broken")
	SaveManager.load_save()
	assert_eq(SaveManager.data, SaveData.defaults(), "기본값으로 시작")
	assert_true(FileAccess.file_exists(PATH + ".bad"), "깨진 파일은 .bad로 남김")
	assert_false(FileAccess.file_exists(PATH), "본 파일 자리는 비움")
	assert_true(SaveManager.save(), "옮겼으면 저장은 막히지 않음")


func test_reads_tmp_when_main_missing() -> void:
	_write_encrypted(PATH + ".tmp", JSON.stringify({"version": SaveData.VERSION, "currency": 77}))
	SaveManager.load_save()
	assert_eq(SaveManager.get_currency(), 77)


func test_failed_save_rolls_back_unlock_and_upgrade() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(1000)
	SaveManager._save_blocked = true
	var skill: SkillData = load("res://data/skills/spin_slash.tres")
	var weapon: WeaponData = load("res://data/weapons/default.tres")
	assert_false(SaveManager.tx.try_unlock_skill(skill))
	assert_eq(SaveManager.tx.try_upgrade_weapon(weapon), WeaponUpgrade.Result.CANNOT)
	assert_eq(SaveManager.get_currency(), 1000, "재화 그대로")
	assert_eq(SaveManager.unlocked_skill_ids(), [], "해금 안 됨")
	assert_eq(SaveManager.get_weapon_level(weapon), 0, "강화 안 됨")


func test_blocked_save_returns_false() -> void:
	watch_signals(Events)
	SaveManager._save_blocked = true
	assert_false(SaveManager.save())
	assert_false(FileAccess.file_exists(PATH))
	assert_signal_emit_count(Events, "save_failed", 1, "화면에 알림")


func test_upgrade_fail_and_drop_are_saved() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(10000)
	var weapon: WeaponData = (load("res://data/weapons/default.tres") as WeaponData).duplicate()
	weapon.success_rates = PackedFloat32Array([1, 1, 1, 1, 1, 1, 0, 0, 0, 0])
	weapon.drop_from_level = 6
	for i in 6:
		assert_eq(SaveManager.tx.try_upgrade_weapon(weapon), WeaponUpgrade.Result.SUCCESS)
	var before: int = SaveManager.get_currency()
	assert_eq(SaveManager.tx.try_upgrade_weapon(weapon), WeaponUpgrade.Result.DROP, "+6 실패 → 하락")
	assert_eq(SaveManager.get_weapon_level(weapon), 5)
	assert_eq(SaveManager.get_currency(), before - weapon.upgrade_costs[6], "재화는 잃음")
	weapon.drop_from_level = 99
	assert_eq(SaveManager.tx.try_upgrade_weapon(weapon), WeaponUpgrade.Result.SUCCESS, "+5는 성공(1)")
	assert_eq(SaveManager.tx.try_upgrade_weapon(weapon), WeaponUpgrade.Result.FAIL)
	assert_eq(SaveManager.get_weapon_level(weapon), 6, "실패는 그대로")


func test_loadout_is_per_weapon() -> void:
	SaveManager.data["loadouts"] = {}
	SaveManager.data["selected_weapon"] = "default"
	assert_true(SaveManager.set_loadout_and_runes([{"skill": "a", "rune": ""}], {}), "기본 무기(검) 칸 저장")
	SaveManager.data["selected_weapon"] = "bow"
	assert_eq(SaveManager.get_loadout(), [], "활은 빈 칸으로 시작")
	assert_true(SaveManager.set_loadout_and_runes([{"skill": "b", "rune": ""}], {}))
	SaveManager.data["selected_weapon"] = "default"
	assert_eq(SaveManager.get_loadout()[0]["skill"], "a", "검 칸은 그대로")
	SaveManager.data["selected_weapon"] = "bow"
	assert_eq(SaveManager.get_loadout()[0]["skill"], "b")


func test_try_fuse_weapon_keeps_ingredients_and_spends_currency() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var r: WeaponRecipe = run.weapon_recipes[0].duplicate()
	SaveManager.data["currency"] = r.cost + 10
	SaveManager.data["unlocked_weapons"] = ["staff"]
	SaveManager.data["weapon_levels"] = {String(r.a.id): r.min_level, String(r.b.id): r.min_level}
	SaveManager.data["weapon_stages"] = {String(r.a.id): {"unlocked": r.min_stage + 1, "selected": 0}, String(r.b.id): {"unlocked": r.min_stage + 3, "selected": 0}}
	r.success_rate = 1.0
	assert_eq(SaveManager.tx.try_fuse_weapon(r), Fusion.Result.SUCCESS)
	assert_eq(SaveManager.get_currency(), 10)
	assert_true(SaveManager.unlocked_weapon_ids().has(String(r.result.id)))
	assert_eq(SaveManager.get_weapon_level(r.a), r.min_level, "재료 무기 강화는 그대로")
	assert_eq(SaveManager.unlocked_stage(String(r.result.id)), r.min_stage + 1, "합성 무기는 재료 중 낮은 단계에서 시작")
	assert_eq(SaveManager.tx.try_fuse_weapon(r), Fusion.Result.CANNOT, "이미 가졌으면 다시 안 됨")


func test_set_selected_look_saves_and_reloads() -> void:
	var look: LookData = load("res://data/looks/female.tres")
	SaveManager.data = SaveData.defaults()
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.GENDER), "")
	assert_true(SaveManager.set_selected_look(look))
	SaveManager.load_save()
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.GENDER), "female")
	var hair: LookData = load("res://data/looks/long_hair.tres")
	assert_true(SaveManager.set_selected_look(hair))
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.GENDER), "female", "다른 부위는 그대로")
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.HAIR), "long_hair")


func test_weapon_fusion_needs_stage_clears() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var r: WeaponRecipe = run.weapon_recipes[0].duplicate()
	SaveManager.data["currency"] = r.cost
	SaveManager.data["unlocked_weapons"] = ["staff"]
	SaveManager.data["weapon_levels"] = {String(r.a.id): r.min_level, String(r.b.id): r.min_level}
	SaveManager.data["weapon_stages"] = {String(r.a.id): {"unlocked": r.min_stage, "selected": 0}, String(r.b.id): {"unlocked": r.min_stage + 1, "selected": 0}}
	assert_eq(SaveManager.tx.try_fuse_weapon(r), Fusion.Result.CANNOT, "한 재료가 단계 클리어 부족")


func _paid_weapon(cost: int) -> WeaponData:
	var w: WeaponData = WeaponData.new()
	w.id = &"zz_paid"
	w.unlock_cost = cost
	return w


func test_try_unlock_weapon_spends_currency_and_unlocks() -> void:
	SaveManager.data = SaveData.defaults()
	var w: WeaponData = _paid_weapon(500)
	SaveManager.add_currency(499)
	assert_false(SaveManager.tx.try_unlock_weapon(w), "모자라면 못 산다")
	assert_eq(SaveManager.get_currency(), 499)
	SaveManager.add_currency(1)
	assert_true(SaveManager.tx.try_unlock_weapon(w))
	assert_eq(SaveManager.get_currency(), 0)
	assert_eq(SaveManager.unlocked_weapon_ids(), ["zz_paid"])
	assert_false(SaveManager.tx.try_unlock_weapon(w), "이미 가졌으면 다시 안 된다")


func test_try_unlock_weapon_rolls_back_when_save_fails() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(500)
	SaveManager._save_blocked = true
	assert_false(SaveManager.tx.try_unlock_weapon(_paid_weapon(500)))
	assert_eq(SaveManager.get_currency(), 500, "재화 그대로")
	assert_eq(SaveManager.unlocked_weapon_ids(), [])


func test_file_is_encrypted_not_plain_json() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(12345)
	assert_true(SaveManager.save())
	assert_false(FileAccess.get_file_as_string(PATH).contains("currency"), "메모장으로 읽히지 않음")


func test_plain_json_is_not_accepted() -> void:
	_write(PATH, JSON.stringify({"version": SaveData.VERSION, "currency": 999999}))
	SaveManager.load_save()
	assert_eq(SaveManager.get_currency(), 0, "평문으로 바꿔 넣은 파일은 안 읽힘")
	assert_true(FileAccess.file_exists(PATH + ".bad"))


func test_tampered_file_restores_last_good_backup() -> void:
	SaveManager.backup_any_path = true
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(10)
	assert_true(SaveManager.save())
	SaveManager.add_currency(5)
	assert_true(SaveManager.save())
	assert_true(FileAccess.file_exists(PATH + ".bak"), "직전 정상본")
	# 암호화 파일 한가운데 바이트를 바꾼다(손으로 고친 것과 같음).
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(PATH)
	bytes[bytes.size() / 2] ^= 0xFF  # 끝쪽은 세이브 길이에 따라 채움(padding) 바이트일 수 있어 한가운데를 바꾼다.
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	SaveManager.load_save()
	assert_eq(SaveManager.get_currency(), 10, "고친 파일 대신 직전 정상본")
	assert_engine_error("md5", "엔진이 내용 검사 실패를 알림")
	assert_true(FileAccess.file_exists(PATH + ".bad"))


func test_buy_looks_pays_once_and_rolls_back() -> void:
	SaveManager.data = SaveData.defaults()
	var pin: LookData = load("res://data/looks/hairpin.tres")
	var crown: LookData = load("res://data/looks/crown.tres")
	var worn: Array[LookData] = [pin, crown]
	SaveManager.add_currency(pin.price - 1)
	assert_false(SaveManager.tx.try_buy_looks(worn), "재화가 모자라면 못 산다")
	assert_eq(SaveManager.owned_look_ids(), [])
	SaveManager.add_currency(1)
	SaveManager._save_blocked = true
	assert_false(SaveManager.tx.try_buy_looks(worn), "저장 실패")
	assert_eq(SaveManager.get_currency(), pin.price, "저장 실패면 되돌림")
	SaveManager._save_blocked = false
	assert_true(SaveManager.tx.try_buy_looks(worn))
	assert_eq(SaveManager.get_currency(), 0, "업적 보상(왕관)은 값 없음")
	assert_eq(SaveManager.owned_look_ids(), ["hairpin"])
	assert_true(SaveManager.tx.try_buy_looks(worn), "산 것은 다시 안 낸다")
	assert_eq(SaveManager.get_currency(), 0)


## 디스크가 꽉 찬 상황 흉내: 임시 파일을 다시 읽으면 내용이 다르다.
class ShortWrite extends "res://autoload/save_manager.gd":
	func read_encrypted(path: String) -> String:
		return super.read_encrypted(path).left(-5)


func test_truncated_write_keeps_the_good_save_and_backup() -> void:
	SaveManager.backup_any_path = true
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(10)
	assert_true(SaveManager.save())
	SaveManager.add_currency(10)
	assert_true(SaveManager.save())
	watch_signals(Events)
	var broken: ShortWrite = autofree(ShortWrite.new())
	broken.save_path = PATH
	broken.backup_any_path = true
	assert_false(broken.save())
	assert_false(broken.save(), "두 번 이어져도")
	assert_signal_emit_count(Events, "save_failed", 2)
	assert_push_error_count(2)
	assert_eq(SaveData.parse(SaveManager.read_encrypted(PATH))["currency"], 20.0)
	assert_eq(SaveData.parse(SaveManager.read_encrypted(PATH + ".bak"))["currency"], 10.0)


func test_repeated_save_failures_show_one_notice() -> void:
	var toast: AchievementToast = add_child_autofree(AchievementToast.new())
	toast.show_save_failed()
	toast.show_save_failed()
	assert_eq(toast._title.text, "SAVE_FAILED_TITLE")
	assert_eq(toast._queue.size(), 0, "떠 있는 동안 더 쌓지 않음")
	toast.show_trophy("X")
	toast._next()
	assert_true(toast._badge.visible, "다음 알림은 원래 모양")
