extends GutTest
# RunRecords: 판 기록 정렬·상위 N개·세이브 정리, 세이브 v22 변환.


func _e(progress: int, kills: int, victory: bool = false) -> Dictionary:
	return RunRecords.make("sword", 0, progress, kills, victory, "2026-12-15")


func test_higher_progress_ranks_first_then_kills() -> void:
	var list: Array = []
	list = RunRecords.insert(list, _e(5, 100))["list"]
	var r: Dictionary = RunRecords.insert(list, _e(8, 10))
	assert_eq(r["rank"], 0)
	list = r["list"]
	r = RunRecords.insert(list, _e(5, 200))
	assert_eq(r["rank"], 1, "도달이 같으면 처치가 많은 쪽이 위")
	assert_eq(r["list"].size(), 3)


func test_tie_goes_below_existing() -> void:
	var list: Array = RunRecords.insert([], _e(5, 100))["list"]
	assert_eq(RunRecords.insert(list, _e(5, 100))["rank"], 1, "완전히 같으면 먼저 한 기록이 위")


func test_only_top_n_kept() -> void:
	var list: Array = []
	for i in 12:
		list = RunRecords.insert(list, _e(i + 1, 0))["list"]
	assert_eq(list.size(), RunRecords.MAX_PER_MODE)
	assert_eq(list[0]["progress"], 12)
	assert_eq(RunRecords.insert(list, _e(1, 0))["rank"], -1, "상위에 못 들면 -1")


func test_insert_does_not_change_original() -> void:
	var list: Array = [_e(5, 1)]
	RunRecords.insert(list, _e(9, 1))
	assert_eq(list.size(), 1)


func test_clean_drops_broken_entries_and_sorts() -> void:
	var raw: Dictionary = {"MODE_STAGE": [{"progress": 3, "kills": 5}, "garbage", {"progress": 9, "kills": 1, "victory": true}], 7: [], "MODE_X": "bad"}
	var out: Dictionary = RunRecords.clean(raw)
	assert_eq(out["MODE_STAGE"].size(), 2)
	assert_eq(out["MODE_STAGE"][0]["progress"], 9)
	assert_true(out["MODE_STAGE"][0]["victory"])
	assert_false(out.has("MODE_X"))
	assert_eq(RunRecords.clean("nope"), {})


func test_old_save_gets_empty_records_at_current_version() -> void:
	var out: Dictionary = SaveData.migrate({"version": 21, "currency": 5})
	assert_eq(out["records"], {})
	assert_eq(out["version"], SaveData.VERSION)
	assert_eq(SaveData.VERSION, 22)
