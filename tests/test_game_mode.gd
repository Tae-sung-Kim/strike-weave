extends GutTest
# 게임 모드: 보스 러시 데이터와 RunManager의 모드별 웨이브·보상 선택.


func after_each() -> void:
	RunManager.selected_mode = 0


func test_normal_mode_uses_run_waves() -> void:
	RunManager.selected_mode = 0
	assert_eq(RunManager.waves(), RunManager.run_data().waves)
	assert_true(RunManager.mode().grants_tier)


func test_boss_rush_is_all_boss_waves_and_protects_tier() -> void:
	RunManager.selected_mode = 1
	var waves: Array[WaveData] = RunManager.waves()
	assert_eq(waves.size(), 6)
	for w in waves:
		assert_true(w.is_boss_wave)
		assert_eq(w.entries.size(), 1)
	assert_false(RunManager.mode().grants_tier)
	assert_gt(RunManager.mode().level_ups_per_wave, 0)


func test_mode_index_is_clamped() -> void:
	RunManager.selected_mode = 99
	assert_eq(RunManager.mode(), RunManager.MODES[RunManager.MODES.size() - 1])


func test_time_attack_has_run_limit_and_protects_tier() -> void:
	RunManager.selected_mode = 2
	assert_gt(RunManager.mode().run_time_limit, 0.0)
	assert_false(RunManager.mode().grants_tier)
	assert_eq(RunManager.waves(), RunManager.run_data().waves, "웨이브는 일반과 같다")


func test_run_time_left_is_negative_without_limit() -> void:
	RunManager.selected_mode = 0
	assert_lt(RunManager.run_time_left(), 0.0)


func test_time_bonus() -> void:
	assert_eq(RunReward.time_bonus(95.9, 2), 190)
	assert_eq(RunReward.time_bonus(-5.0, 2), 0)
	assert_eq(RunReward.time_bonus(30.0, -1), 0)


func test_time_attack_turns_off_wave_time_limits() -> void:
	var wave: WaveData = RunManager.run_data().waves[0]
	assert_gt(wave.time_limit, 0.0, "전제: 일반 웨이브는 시간 제한이 있다")
	RunManager.selected_mode = 0
	assert_eq(RunManager.wave_time_limit(wave), wave.time_limit)
	RunManager.selected_mode = 2
	assert_eq(RunManager.wave_time_limit(wave), 0.0)
