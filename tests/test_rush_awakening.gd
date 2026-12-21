extends GutTest
# 보스 러시 각성: 단계 모드 시련과 따로 저장, 10단계까지, 이기면 다음 각성이 열린다.

var _rush: GameMode = load("res://data/modes/boss_rush.tres")
var _stage: GameMode = load("res://data/modes/stage.tres")
var _run: RunData = load("res://data/waves/run_default.tres")
var _orig_data: Dictionary
var _orig_path: String


func before_each() -> void:
	_orig_data = SaveManager.data
	_orig_path = SaveManager.save_path
	SaveManager.data = SaveData.defaults()
	SaveManager.save_path = "user://test_rush_awakening.json"


func after_each() -> void:
	DirAccess.remove_absolute("user://test_rush_awakening.json")
	SaveManager.data = _orig_data
	SaveManager.save_path = _orig_path


func test_rush_has_ten_awakenings() -> void:
	assert_eq(_rush.tier_count, 21, "기본 + 각성 1~20")
	assert_almost_eq(_rush.power_bonus(10, _run.difficulties[-1]), pow(1.12, 10) - 1.0, 0.0001, "각성 10 = 약 +211%")


func test_rush_tiers_are_separate_from_stage() -> void:
	SaveManager.record_run_tier(0, _rush.tier_count, true, _rush)
	assert_eq(SaveManager.get_unlocked_tier(_rush), 1)
	assert_eq(SaveManager.get_unlocked_tier(), 0, "단계 모드 시련은 그대로")
	SaveManager.set_selected_tier(1, _rush)
	assert_eq(SaveManager.get_selected_tier(_rush), 1)
	assert_eq(SaveManager.get_selected_tier(_stage), 0)


func test_unlocks_up_to_max_and_only_on_highest_win() -> void:
	for t in 30:
		SaveManager.record_run_tier(SaveManager.get_unlocked_tier(_rush), _rush.tier_count, true, _rush)
	assert_eq(SaveManager.get_unlocked_tier(_rush), _rush.tier_count - 1, "마지막 각성에서 멈춤")
	SaveManager.data = SaveData.defaults()
	SaveManager.record_run_tier(0, _rush.tier_count, false, _rush)
	assert_eq(SaveManager.get_unlocked_tier(_rush), 0, "지면 안 열림")


func test_settlement_unlocks_rush_awakening_on_victory() -> void:
	var drops: Array[Resource] = []
	RunSettlement.grant(0, 6, true, _run, _rush, _run.difficulties[0], 0, drops)
	assert_eq(SaveManager.get_unlocked_tier(_rush), 1)


func test_trophy_chance_keeps_rising_until_cap() -> void:
	assert_gt(_rush.trophy_run_chance(10), _rush.trophy_run_chance(4))
	assert_true(_rush.trophy_run_chance(10) <= _rush.trophy_max_chance)


func test_migrate_cleans_mode_tiers() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 27
	old.erase("mode_tiers")
	assert_eq(SaveData.migrate(old)["mode_tiers"], {})
	old["mode_tiers"] = {"MODE_BOSS_RUSH": {"unlocked_tier": 3.0, "selected_tier": 9}, "bad": 5}
	assert_eq(SaveData.migrate(old)["mode_tiers"], {"MODE_BOSS_RUSH": {"unlocked_tier": 3, "selected_tier": 3}})
