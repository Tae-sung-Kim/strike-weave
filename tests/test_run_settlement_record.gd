extends GutTest
# RunSettlement.record: 단계를 깰 때마다 단계 기록을 남기고, 신기록 여부를 돌려준다. 임시 세이브 경로만 쓴다.

const PATH: String = "user://zz_test_record.json"

var _orig_path: String
var _orig_data: Dictionary
var _mode: GameMode


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data.duplicate(true)
	SaveManager.save_path = PATH
	SaveManager.data = SaveData.defaults()
	_mode = GameMode.new()
	_mode.display_name = "MODE_ZZ_TEST"


func after_each() -> void:
	for p in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func _clear(stage: int, clear_time: float = 30.0, weapon: String = "default") -> Dictionary:
	return RunSettlement.record(_mode, weapon, 0, stage, clear_time, 10, false)


func test_each_cleared_stage_adds_one_line() -> void:
	for stage in [1, 2, 3]:
		assert_true(_clear(stage, 10.0 * stage)["changed"])
	var list: Array = SaveManager.records("MODE_ZZ_TEST")
	assert_eq(list.size(), 3)
	assert_eq(list[0]["progress"], 3)
	assert_eq(list[2]["time"], 10.0)
	assert_eq(SaveManager.records(RunRecords.weapon_key("MODE_ZZ_TEST", "default")).size(), 3)


func test_zero_cleared_records_nothing() -> void:
	assert_false(_clear(0)["changed"])
	assert_eq(SaveManager.records("MODE_ZZ_TEST").size(), 0)


func test_first_clears_are_not_new_best_but_faster_or_higher_later_is() -> void:
	assert_false(_clear(3, 30.0)["new_best"], "비교할 이전 기록이 없다")
	assert_true(_clear(4, 50.0)["new_best"], "더 높은 단계")
	assert_false(_clear(2, 10.0)["new_best"], "낮은 단계를 처음 깸: 기록은 생기지만 신기록은 아님")
	assert_true(_clear(4, 40.0)["new_best"], "같은 단계를 더 빨리")
	var slower: Dictionary = _clear(4, 80.0)
	assert_false(slower["changed"])
	assert_false(slower["new_best"])


func test_per_weapon_list_is_separate_but_overall_keeps_the_fastest() -> void:
	_clear(2, 50.0, "sword")
	var r: Dictionary = _clear(2, 40.0, "bow")
	assert_true(r["changed"])
	assert_eq(SaveManager.records("MODE_ZZ_TEST").size(), 1, "전체는 단계마다 한 줄")
	assert_eq(SaveManager.records("MODE_ZZ_TEST")[0]["weapon"], "bow")
	assert_eq(SaveManager.records(RunRecords.weapon_key("MODE_ZZ_TEST", "sword"))[0]["time"], 50.0)
	assert_eq(SaveManager.records(RunRecords.weapon_key("MODE_ZZ_TEST", "bow"))[0]["time"], 40.0)


func test_record_is_saved_to_disk() -> void:
	_clear(3)
	assert_true(FileAccess.file_exists(PATH))
