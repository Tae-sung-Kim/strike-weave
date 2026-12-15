extends GutTest
# RunRecords: 단계별 기록(단계마다 한 줄, 가장 빠른 시간으로 갱신), 세이브 정리.


func _e(progress: int, clear_time: float = 60.0, kills: int = 0, weapon: String = "sword") -> Dictionary:
	return RunRecords.make(weapon, 0, progress, clear_time, kills, false, "2026-12-15")


func test_new_stage_is_inserted_with_higher_stage_first() -> void:
	var list: Array = []
	for p in [2, 5, 1, 3]:
		list = RunRecords.upsert(list, _e(p))["list"]
	assert_eq(list.map(func(e: Dictionary) -> int: return e["progress"]), [5, 3, 2, 1])


func test_same_stage_is_replaced_only_by_a_faster_clear() -> void:
	var list: Array = RunRecords.upsert([], _e(4, 45.0))["list"]
	var slower: Dictionary = RunRecords.upsert(list, _e(4, 60.0))
	assert_false(slower["changed"])
	assert_eq(slower["list"][0]["time"], 45.0)
	var faster: Dictionary = RunRecords.upsert(list, _e(4, 30.0))
	assert_true(faster["changed"])
	assert_true(faster["replaced"])
	assert_eq(faster["list"].size(), 1, "같은 단계는 한 줄")
	assert_eq(faster["list"][0]["time"], 30.0)
	assert_false(RunRecords.upsert(list, _e(4, 45.0))["changed"], "같은 시간이면 먼저 한 기록이 남는다")


func test_unknown_time_loses_to_a_known_time() -> void:
	var old: Dictionary = _e(4, RunRecords.UNKNOWN_TIME)
	assert_eq(old["time"], RunRecords.UNKNOWN_TIME)
	var list: Array = RunRecords.upsert([], old)["list"]
	assert_true(RunRecords.upsert(list, _e(4, 99.0))["replaced"])
	var known: Array = RunRecords.upsert([], _e(4, 99.0))["list"]
	assert_false(RunRecords.upsert(known, old)["changed"])


func test_upsert_does_not_change_the_original_list() -> void:
	var list: Array = RunRecords.upsert([], _e(2))["list"]
	RunRecords.upsert(list, _e(9))
	assert_eq(list.size(), 1)


func test_list_is_capped_and_low_stage_outside_is_dropped() -> void:
	var list: Array = []
	for i in RunRecords.MAX_PER_MODE:
		list = RunRecords.upsert(list, _e(i + 10))["list"]
	assert_eq(list.size(), RunRecords.MAX_PER_MODE)
	assert_false(RunRecords.upsert(list, _e(1))["changed"], "상위에 못 들면 안 바뀐다")
	var top: Dictionary = RunRecords.upsert(list, _e(999))
	assert_eq(top["list"].size(), RunRecords.MAX_PER_MODE)
	assert_eq(top["list"][0]["progress"], 999)


func test_clean_merges_same_stage_to_fastest_and_drops_garbage() -> void:
	var raw: Dictionary = {
		"MODE_STAGE": [
			{"weapon": "sword", "progress": 3, "time": 50.0, "kills": 1},
			{"weapon": "bow", "progress": 3, "time": 40.0, "kills": 2},
			{"weapon": "sword", "progress": 5},
			"junk",
		],
		"bad": "nope",
	}
	var out: Dictionary = RunRecords.clean(raw)
	assert_eq(out["MODE_STAGE"].size(), 2)
	assert_eq(out["MODE_STAGE"][0]["progress"], 5)
	assert_eq(out["MODE_STAGE"][0]["time"], RunRecords.UNKNOWN_TIME, "시간 없는 옛 기록")
	assert_eq(out["MODE_STAGE"][1]["time"], 40.0)
	assert_eq(out["MODE_STAGE"][1]["weapon"], "bow")
	assert_false(out.has("bad"), "목록이 아니면 버린다")
	assert_eq(RunRecords.clean("nope"), {})


func test_keys_and_time_text() -> void:
	assert_eq(RunRecords.weapon_key("MODE_STAGE", "bow"), "MODE_STAGE#bow")
	assert_eq(RunRecords.time_text(125.4), "2:05")
	assert_eq(RunRecords.time_text(59.6), "1:00")
	assert_eq(RunRecords.time_text(RunRecords.UNKNOWN_TIME), "--:--")
