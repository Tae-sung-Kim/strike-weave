extends GutTest
# RunSettlement.record: 기록을 넣고 "신기록!"(new_best) 표시를 정한다. 임시 세이브 경로만 쓴다.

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


func _run(cleared: int, kills: int) -> Dictionary:
	var result: Dictionary = {"cleared": cleared, "kills": kills, "victory": false}
	RunSettlement.record(result, _mode, "default", 0)
	return result


func test_first_run_is_recorded_but_not_a_new_best() -> void:
	var result: Dictionary = _run(3, 10)
	assert_false(result["new_best"], "비교할 이전 기록이 없다")
	assert_eq(SaveManager.records("MODE_ZZ_TEST").size(), 1)


func test_better_run_is_new_best_and_worse_run_is_not() -> void:
	_run(3, 10)
	assert_true(_run(5, 1)["new_best"], "더 멀리 감 = 1등")
	assert_false(_run(2, 99)["new_best"], "1등이 아님")
	assert_eq(SaveManager.records("MODE_ZZ_TEST").size(), 3)


func test_same_result_does_not_beat_the_earlier_one() -> void:
	_run(4, 20)
	assert_false(_run(4, 20)["new_best"], "완전히 같으면 먼저 깬 기록이 위")


func test_record_is_saved_to_disk() -> void:
	_run(3, 10)
	assert_true(FileAccess.file_exists(PATH), "순위에 들면 저장한다")
