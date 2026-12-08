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
	assert_eq(RunReward.total(10, 2, false, run, mode, tier, 0.0), 30)
	mode.reward_scale = 2.0
	assert_eq(RunReward.total(10, 2, true, run, mode, tier, 0.0), 160)
	mode.time_bonus_per_second = 3
	assert_eq(RunReward.total(0, 0, true, run, mode, tier, 10.9), 160)
	mode.endless = true
	mode.endless_bonus_start = 6
	mode.endless_bonus_step = 4
	assert_eq(RunReward.total(0, 8, false, run, mode, tier, 0.0), (80 + 12) * 2)
