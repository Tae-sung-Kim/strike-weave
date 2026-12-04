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
