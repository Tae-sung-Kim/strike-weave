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
