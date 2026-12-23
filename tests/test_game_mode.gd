extends GutTest
# 게임 모드: 단계 모드(기본)와 보스 러시 데이터, RunManager의 모드별 웨이브·보상·강함 선택.


func after_each() -> void:
	RunManager.selected_mode = 0


func test_stage_mode_is_default_open_ended_and_protects_tier_grant() -> void:
	RunManager.selected_mode = 0
	assert_not_null(RunManager.mode().stage_spec)
	assert_true(RunManager.mode().open_ended())
	assert_false(RunManager.mode().grants_tier, "시련은 보스 단계 클리어로 열린다")


func test_boss_rush_is_all_boss_waves_and_protects_tier() -> void:
	RunManager.selected_mode = RunManager.MODES.find(preload("res://data/modes/boss_rush.tres"))
	var waves: Array[WaveData] = RunManager.waves()
	assert_eq(waves.size(), 6)
	for w in waves:
		assert_true(w.is_boss_wave)
		assert_eq(w.entries.size(), 1)
	assert_false(RunManager.mode().grants_tier)
	assert_false(RunManager.mode().open_ended())


func test_mode_index_is_clamped() -> void:
	RunManager.selected_mode = 99
	assert_eq(RunManager.mode(), RunManager.MODES[RunManager.MODES.size() - 1])


func test_depth_power_follows_stage_only_in_stage_mode() -> void:
	RunManager.selected_mode = 0
	assert_eq(RunManager.depth_power(0), 1.0)
	assert_gt(RunManager.depth_power(9), RunManager.depth_power(1))
	RunManager.selected_mode = RunManager.MODES.find(preload("res://data/modes/boss_rush.tres"))
	assert_eq(RunManager.depth_power(9), 1.0)

