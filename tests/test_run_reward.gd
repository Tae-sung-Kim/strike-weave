extends GutTest
# RunReward: 판 종료 재화.

var run: RunData


func before_each() -> void:
	run = RunData.new()
	run.reward_per_kill = 1
	run.reward_per_wave = 10
	run.victory_bonus = 50


func test_defeat() -> void:
	assert_eq(RunReward.reward(23, 2, false, run), 43)


func test_victory_bonus() -> void:
	assert_eq(RunReward.reward(60, 4, true, run), 150)


func test_negative_clamped() -> void:
	assert_eq(RunReward.reward(-3, -1, false, run), 0)


func test_total_applies_mode_tier_and_bonuses() -> void:
	var run: RunData = RunData.new()
	run.reward_per_kill = 1
	run.reward_per_wave = 10
	run.victory_bonus = 50
	var mode: GameMode = GameMode.new()
	var tier: DifficultyData = DifficultyData.new()
	assert_eq(RunReward.total(10, 2, false, run, mode, tier), 30)
	mode.reward_scale = 2.0
	assert_eq(RunReward.total(10, 2, true, run, mode, tier), 160)


func test_rush_reward_grows_slowly_per_awakening() -> void:
	var rush: GameMode = load("res://data/modes/boss_rush.tres")
	var top: DifficultyData = RunManager.RUN.difficulties[-1]
	assert_eq(rush.reward_scale_for(0, top), 1.0, "각성 단계로 정하므로 난이도 데이터 배율은 안 씀")
	assert_almost_eq(rush.reward_scale_for(10, top), 1.5, 0.001, "각성 10 = ×1.5")
	var stage: GameMode = load("res://data/modes/stage.tres")
	assert_eq(stage.reward_scale_for(4, top), top.reward_scale, "단계 모드는 그대로")


## 높은 단계일수록 처치·단계 보상이 단계마다 10%씩 더 붙는다(더하기, 2026-12-28 사용자).
func test_stage_extra_adds_per_stage() -> void:
	var spec: StageSpec = load("res://data/stages/default.tres")
	assert_eq(RunReward.stage_extra(10.0, 1, spec), 0.0)
	assert_almost_eq(RunReward.stage_extra(10.0, 21, spec), 20.0, 0.001)
	assert_eq(RunReward.stage_extra(10.0, 21, null), 0.0, "보스 러시는 그대로")


func test_run_counts_extra_by_the_stage_it_was_earned_in() -> void:
	var index: int = RunManager._wave_index
	var mode: int = RunManager.selected_mode
	RunManager.selected_mode = 0
	var stages: RefCounted = RunManager.stages
	stages.reset()
	RunManager._wave_index = 10
	for i in 20:
		stages.count_kill()
	stages.count_wave()
	assert_almost_eq(stages.extra_kills, 20.0, 0.001, "11단계 20마리 = +100%")
	assert_almost_eq(stages.extra_waves, 10.0, 0.001)
	RunManager.selected_mode = RunManager.MODES.find(load("res://data/modes/boss_rush.tres"))
	stages.count_kill()
	assert_almost_eq(stages.extra_kills, 20.0, 0.001, "보스 러시는 안 는다")
	stages.reset()
	assert_eq(stages.extra_kills + stages.extra_waves, 0.0)
	RunManager._wave_index = index
	RunManager.selected_mode = mode
