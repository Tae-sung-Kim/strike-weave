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
