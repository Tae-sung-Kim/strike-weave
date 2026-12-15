extends GutTest
# RunRecords: 판 기록 정렬·상위 N개·세이브 정리, 세이브 v22 변환.


func _e(progress: int, kills: int, victory: bool = false, clear_time: float = 60.0) -> Dictionary:
	return RunRecords.make("sword", 0, progress, clear_time, kills, victory, "2026-12-15")


func test_higher_progress_ranks_first_then_kills_when_times_tie() -> void:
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
	assert_eq(SaveData.VERSION, 23)


func test_higher_stage_beats_faster_lower_stage() -> void:
	var fast_stage_1: Dictionary = _e(1, 5, false, 10.0)
	var slow_stage_2: Dictionary = _e(2, 5, false, 20.0)
	assert_true(RunRecords.better(slow_stage_2, fast_stage_1), "2단계가 20초여도 1단계 10초보다 위")
	assert_false(RunRecords.better(fast_stage_1, slow_stage_2))


func test_same_stage_shorter_clear_time_ranks_first() -> void:
	assert_true(RunRecords.better(_e(4, 1, false, 30.0), _e(4, 99, false, 45.0)), "처치가 적어도 더 빨리 깬 쪽이 위")
	var list: Array = RunRecords.insert([], _e(4, 10, false, 45.0))["list"]
	assert_eq(RunRecords.insert(list, _e(4, 10, false, 30.0))["rank"], 0)


func test_unknown_time_ranks_below_any_known_time_at_same_stage() -> void:
	var old: Dictionary = _e(4, 99, false, RunRecords.UNKNOWN_TIME)
	var timed: Dictionary = _e(4, 1, false, 999.0)
	assert_true(RunRecords.better(timed, old))
	assert_false(RunRecords.better(old, timed))
	assert_true(RunRecords.better(_e(5, 0, false, RunRecords.UNKNOWN_TIME), timed), "단계가 높으면 시간을 몰라도 위")


func test_clean_fills_unknown_time_for_old_entries_and_keeps_weapon_lists() -> void:
	var raw: Dictionary = {"MODE_STAGE": [{"progress": 3, "kills": 5}, {"progress": 3, "kills": 1, "time": 20.5}], "MODE_STAGE#sword": [{"progress": 2, "kills": 1, "time": 9}]}
	var out: Dictionary = RunRecords.clean(raw)
	assert_eq(out["MODE_STAGE"][0]["time"], 20.5, "시간이 있는 기록이 시간 모르는 옛 기록보다 위")
	assert_eq(out["MODE_STAGE"][1]["time"], RunRecords.UNKNOWN_TIME)
	assert_eq(out["MODE_STAGE#sword"][0]["time"], 9.0)


func test_weapon_key_and_time_text() -> void:
	assert_eq(RunRecords.weapon_key("MODE_STAGE", "bow"), "MODE_STAGE#bow")
	assert_eq(RunRecords.time_text(125.4), "2:05")
	assert_eq(RunRecords.time_text(59.6), "1:00")
	assert_eq(RunRecords.time_text(RunRecords.UNKNOWN_TIME), "--:--")
