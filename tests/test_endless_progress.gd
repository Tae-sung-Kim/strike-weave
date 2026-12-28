extends GutTest

const ID: String = "sword"


func _entries(unlocked: int) -> Dictionary:
	return {ID: {"unlocked": unlocked, "selected": 0, "bonus": unlocked - 1}}


func test_starts_open_after_boss() -> void:
	var e: Dictionary = _entries(1)
	assert_eq(EndlessProgress.starts(e, ID, 10), [1] as Array[int])
	assert_eq(EndlessProgress.record_clear(e, ID, 9, false), 0)
	assert_eq(EndlessProgress.record_clear(e, ID, 10, true), 11)
	EndlessProgress.record_clear(e, ID, 20, true)
	assert_eq(EndlessProgress.starts(e, ID, 10), [1, 11, 21] as Array[int])
	assert_eq(EndlessProgress.best(e, ID), 20)


func test_best_never_goes_down_and_checkpoint_not_reopened() -> void:
	var e: Dictionary = _entries(1)
	EndlessProgress.record_clear(e, ID, 20, true)
	assert_eq(EndlessProgress.record_clear(e, ID, 10, true), 0)
	EndlessProgress.record_clear(e, ID, 5, false)
	assert_eq(EndlessProgress.best(e, ID), 20)


func test_select_only_open_starts() -> void:
	var e: Dictionary = _entries(1)
	EndlessProgress.record_clear(e, ID, 10, true)
	assert_eq(EndlessProgress.selected(e, ID, 10), 1)
	EndlessProgress.step(e, ID, 10, 1)
	assert_eq(EndlessProgress.selected(e, ID, 10), 11)
	EndlessProgress.step(e, ID, 10, 1)
	assert_eq(EndlessProgress.selected(e, ID, 10), 11, "끝에서 멈춤")
	e[ID]["endless_pick"] = 31
	assert_eq(EndlessProgress.selected(e, ID, 10), 1, "안 열린 시작 지점은 1로")


func test_bonus_shared_between_modes() -> void:
	var e: Dictionary = _entries(14)
	# 무한 모드에서 14·15를 깨면 받는다.
	assert_true(EndlessProgress.claim_bonus(e, ID, 14))
	assert_true(EndlessProgress.claim_bonus(e, ID, 15))
	# 단계 모드에서 같은 단계를 깨면(단계는 열리지만) 다시 받지 않는다.
	assert_false(EndlessProgress.claim_bonus(e, ID, 14))
	assert_true(StageProgress.record_clear(e, ID, 14))
	assert_false(EndlessProgress.claim_bonus(e, ID, 15))
	assert_true(EndlessProgress.claim_bonus(e, ID, 16))


func test_bonus_old_entry_without_key() -> void:
	var e: Dictionary = {ID: {"unlocked": 5, "selected": 0}}
	assert_false(EndlessProgress.claim_bonus(e, ID, 4), "이미 깬 단계")
	assert_true(EndlessProgress.claim_bonus(e, ID, 5), "열린 마지막 단계의 첫 클리어")


func test_open_after_stage_mode_clears() -> void:
	assert_false(EndlessProgress.is_open(_entries(10), ID, 10))
	assert_true(EndlessProgress.is_open(_entries(11), ID, 10))


func test_migrate_v33_fills_endless_and_bonus() -> void:
	var out: Dictionary = SaveData.migrate({"version": 33, "weapon_stages": {ID: {"unlocked": 14, "selected": 3}}})
	var s: Dictionary = out["weapon_stages"][ID]
	assert_eq(s["bonus"], 13)
	assert_eq(s["endless_best"], 0)
	assert_eq(s["endless_top"], 1)
	assert_eq(out["version"], SaveData.VERSION)


func test_wave_reward_scaled_kills_not() -> void:
	var run: RunData = RunData.new()
	run.reward_per_kill = 2
	run.reward_per_wave = 10
	assert_eq(RunReward.reward(5, 3, false, run, 0.6), 10 + 18)
	assert_eq(RunReward.reward(5, 3, false, run), 10 + 30)


func test_run_manager_endless_rules() -> void:
	var orig_path: String = SaveManager.save_path
	var orig_data: Dictionary = SaveManager.data.duplicate(true)
	SaveManager.save_path = "user://zz_test_endless.json"
	SaveManager.data = SaveData.defaults()
	RunManager.selected_mode = RunManager.MODES.find(preload("res://data/modes/endless.tres"))
	var m: GameMode = RunManager.mode()
	assert_true(m.endless)
	SaveManager.set_selected_tier(3)
	assert_eq(RunManager.tier_index(), 0, "시련 고정")
	assert_eq(RunManager.wave_time_limit(StageGen.make(10, m.stage_spec)), 0.0, "보스 단계는 시간 초과 없음")
	RunManager._ended = false
	RunManager._wave_index = 0
	RunManager._start_index = 0
	RunManager.stages.banked_waves = 0
	RunManager._endless.failed = 0
	RunManager.stages.stage_bonus = 0
	RunManager.stages.bonus_stage = 0
	RunManager._on_wave_timed_out(0)
	assert_eq(RunManager._wave_index, 1)
	assert_eq(RunManager._unbanked_waves(), 0, "시간 초과한 단계는 단계 보상 없음")
	# 10단계(보스)를 클리어: 체크포인트가 열리고 보너스를 받지만 단계 모드는 그대로.
	watch_signals(Events)
	RunManager._wave_index = 9
	RunManager.stages.record_stage_clear()
	assert_signal_emitted_with_parameters(Events, "checkpoint_opened", [11])
	var id: String = RunManager.weapon_id()
	assert_eq(EndlessProgress.top(SaveManager.data["weapon_stages"], id), 11)
	assert_gt(RunManager.stages.stage_bonus, 0)
	assert_eq(int(SaveManager.data["weapon_stages"][id]["bonus"]), 0, "받음 표시는 재화를 줄 때 쓴다(도중에 창을 닫아도 보너스가 남게)")
	assert_eq(SaveManager.unlocked_stage(id), 1, "단계 모드 진행은 안 열림")
	# 쉬는 동안 끝나도 방금 깬 단계 보상을 센다(지나온 9단계 - 실패 1 + 방금 깬 1).
	assert_eq(RunManager._unbanked_waves(), 9)
	RunManager._grant_reward(false)
	assert_eq(int(SaveManager.data["weapon_stages"][id]["bonus"]), 10, "재화를 주면 받음 표시")
	RunManager._ended = true
	RunManager._run_id += 1
	RunManager.selected_mode = 0
	for p in [SaveManager.save_path, SaveManager.save_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = orig_path
	SaveManager.data = orig_data


func test_stage_mode_skipped_stage_keeps_its_bonus() -> void:
	var orig_path: String = SaveManager.save_path
	var orig_data: Dictionary = SaveManager.data.duplicate(true)
	var orig_mode: int = RunManager.selected_mode
	var orig_index: int = RunManager._wave_index
	SaveManager.save_path = "user://zz_test_skip.json"
	SaveManager.data = SaveData.defaults()
	RunManager.selected_mode = 0
	RunManager.stages.stage_bonus = 0
	RunManager.stages.bonus_stage = 0
	var id: String = RunManager.weapon_id()
	SaveManager.data["weapon_stages"][id] = {"unlocked": 4, "selected": 0, "bonus": 3}
	RunManager._wave_index = 5
	RunManager.stages.record_stage_clear()
	assert_eq(RunManager.stages.stage_bonus, 0, "4단계를 시간 초과로 넘기고 6단계를 깨면 보너스 없음")
	assert_eq(SaveManager.unlocked_stage(id), 4)
	RunManager._wave_index = 3
	RunManager.stages.record_stage_clear()
	assert_gt(RunManager.stages.stage_bonus, 0, "4단계를 깨면 받는다")
	assert_eq(SaveManager.unlocked_stage(id), 5)
	RunManager.stages.stage_bonus = 0
	RunManager.stages.bonus_stage = 0
	RunManager._wave_index = orig_index
	RunManager.selected_mode = orig_mode
	for p in [SaveManager.save_path, SaveManager.save_path + ".tmp", SaveManager.save_path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = orig_path
	SaveManager.data = orig_data
