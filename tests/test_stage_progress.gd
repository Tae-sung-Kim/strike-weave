extends GutTest
# StageProgress: 무기별 단계 진행(열기·선택·새 무기 시작 단계), 세이브 v18 변환.


func test_new_weapon_starts_at_a_third_of_deepest() -> void:
	assert_eq(StageProgress.unlocked({}, "sword"), 1)
	var e: Dictionary = {"sword": {"unlocked": 13, "selected": 0}}
	assert_eq(StageProgress.unlocked(e, "staff"), 4)
	assert_eq(StageProgress.unlocked({"sword": {"unlocked": 2, "selected": 0}}, "staff"), 1)


func test_clearing_frontier_opens_next_and_follows_selection() -> void:
	var e: Dictionary = {}
	assert_true(StageProgress.record_clear(e, "sword", 1))
	assert_eq(StageProgress.unlocked(e, "sword"), 2)
	assert_eq(StageProgress.selected(e, "sword"), 2, "선택 없으면 열린 마지막")
	assert_false(StageProgress.record_clear(e, "sword", 1), "이미 깬 단계는 보너스 없음")
	assert_eq(StageProgress.unlocked(e, "sword"), 2)


func test_select_is_clamped_and_kept_when_replaying_lower_stage() -> void:
	var e: Dictionary = {"sword": {"unlocked": 5, "selected": 0}}
	StageProgress.select(e, "sword", 99)
	assert_eq(StageProgress.selected(e, "sword"), 5)
	StageProgress.select(e, "sword", 0)
	assert_eq(StageProgress.selected(e, "sword"), 1)
	StageProgress.select(e, "sword", 3)
	StageProgress.record_clear(e, "sword", 3)
	assert_eq(StageProgress.selected(e, "sword"), 3, "낮은 단계를 반복하면 그 단계 유지")
	assert_eq(StageProgress.unlocked(e, "sword"), 5)


func test_weapons_are_independent() -> void:
	var e: Dictionary = {}
	StageProgress.record_clear(e, "sword", 1)
	StageProgress.record_clear(e, "sword", 2)
	assert_eq(StageProgress.unlocked(e, "sword"), 3)
	assert_eq(StageProgress.unlocked(e, "bow"), 1, "새 무기는 깊이의 3분의 1(3/3=1)")


func test_cleared_count() -> void:
	assert_eq(StageProgress.cleared(1), 0)
	assert_eq(StageProgress.cleared(11), 10)


func test_migrate_v17_adds_weapon_stages() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 17
	old.erase("weapon_stages")
	var m: Dictionary = SaveData.migrate(old)
	assert_eq(m["weapon_stages"], {})
	var bad: Dictionary = SaveData.defaults()
	bad["weapon_stages"] = {"sword": {"unlocked": 0.0, "selected": -2}, "x": 5, 3: {}}
	var out: Dictionary = SaveData.migrate(bad)["weapon_stages"]
	assert_eq(out["sword"], {"unlocked": 1, "selected": 0, "bonus": 0, "endless_best": 0, "endless_top": 1, "endless_pick": 0})
	assert_false(out.has("x"))


func test_stage_mode_uses_stage_gen_and_never_ends() -> void:
	var mode: GameMode = load("res://data/modes/stage.tres")
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_true(mode.open_ended())
	assert_false(RunWaves.is_last(mode, run, 5000))
	assert_true(RunWaves.wave_at(mode, run, 9).is_boss_wave, "10단계는 보스")
	assert_false(RunWaves.wave_at(mode, run, 0).is_boss_wave)



func test_clearing_past_a_timed_out_stage_opens_nothing() -> void:
	var e: Dictionary = {"sword": {"unlocked": 5, "selected": 0, "bonus": 4}}
	assert_false(StageProgress.record_clear(e, "sword", 6), "5단계를 시간 초과로 넘기고 6단계를 깸")
	assert_eq(StageProgress.unlocked(e, "sword"), 5)
	assert_true(StageProgress.record_clear(e, "sword", 5), "5단계를 깨야 6단계가 열린다")
	assert_eq(StageProgress.unlocked(e, "sword"), 6)
