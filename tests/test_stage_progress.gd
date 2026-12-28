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


## 단계 모드 판 하나를 임시 세이브로 돌린다. 5단계에서 시작.
func test_timed_out_stage_pays_no_stage_reward() -> void:
	var orig: Array = _enter_stage_mode(4, 5)
	RunManager._on_wave_timed_out(4)
	assert_eq(RunManager.pending_reward(), 0, "한 마리도 안 잡고 시간 초과")
	assert_eq(RunManager._unbanked_waves(true), 1, "다음 단계를 깨면 그 단계만")
	# "다음 단계"로 미리 받은 뒤에도 실패한 단계를 두 번 빼지 않는다.
	RunManager.stages._bank_cleared_stage()
	RunManager._wave_index += 1
	assert_eq(RunManager._unbanked_waves(), 0)
	assert_eq(RunManager._unbanked_waves(true), 1)
	_leave_stage_mode(orig)


func test_boss_after_a_timed_out_stage_opens_no_trial() -> void:
	var orig: Array = _enter_stage_mode(9, 9)
	var before: int = SaveManager.get_unlocked_tier()
	RunManager.stages.record_stage_clear()
	assert_eq(SaveManager.get_unlocked_tier(), before, "9단계를 넘기고 10단계 보스를 깸")
	SaveManager.data["weapon_stages"][RunManager.weapon_id()]["unlocked"] = 10
	RunManager.stages.record_stage_clear()
	assert_eq(SaveManager.get_unlocked_tier(), before + 1, "열린 10단계 보스를 깸")
	_leave_stage_mode(orig)


func _enter_stage_mode(index: int, unlocked: int) -> Array:
	var orig: Array = [SaveManager.save_path, SaveManager.data.duplicate(true), RunManager.selected_mode]
	SaveManager.save_path = "user://zz_test_stage_mode.json"
	SaveManager.data = SaveData.defaults()
	SaveManager.data["weapon_stages"] = {RunManager.weapon_id(): {"unlocked": unlocked, "selected": 0, "bonus": 0}}
	RunManager.selected_mode = RunManager.MODES.find(preload("res://data/modes/stage.tres"))
	RunManager._ended = false
	RunManager._start_index = index
	RunManager._wave_index = index
	RunManager._kills = 0
	RunManager._endless.reset(false, index, RunManager.weapon_id())
	RunManager.stages.reset()
	return orig


func _leave_stage_mode(orig: Array) -> void:
	RunManager._ended = true
	RunManager._run_id += 1
	RunManager._endless.reset(false, 0, RunManager.weapon_id())
	RunManager.stages.reset()
	for suffix in ["", ".tmp", ".bak"]:
		var p: String = SaveManager.save_path + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = orig[0]
	SaveManager.data = orig[1]
	RunManager.selected_mode = orig[2]
