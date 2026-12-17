extends GutTest
# 보스 러시는 각성 단계마다 (단계+1) × 10%로 적 강함이 오른다. 단계 모드는 난이도 데이터 값을 그대로 쓴다.


func test_boss_rush_steps_by_ten_percent() -> void:
	var mode: GameMode = load("res://data/modes/boss_rush.tres")
	var data: DifficultyData = DifficultyData.new()
	data.power_bonus = 0.25
	assert_almost_eq(mode.power_bonus(0, data), 0.0, 0.0001)
	assert_almost_eq(mode.power_bonus(1, data), 0.1, 0.0001)
	assert_almost_eq(mode.power_bonus(4, data), 0.4, 0.0001)


func test_stage_mode_uses_difficulty_data() -> void:
	var mode: GameMode = load("res://data/modes/stage.tres")
	var data: DifficultyData = DifficultyData.new()
	data.power_bonus = 0.25
	assert_almost_eq(mode.power_bonus(1, data), 0.25, 0.0001)
