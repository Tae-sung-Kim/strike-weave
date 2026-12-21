extends GutTest
# 보스 러시는 각성 단계마다 12%씩 곱으로 적 강함이 오른다(낮은 단계는 완만, 높은 단계는 가파름). 단계 모드는 난이도 데이터 값을 그대로 쓴다.


func test_boss_rush_grows_by_compounding() -> void:
	var mode: GameMode = load("res://data/modes/boss_rush.tres")
	var data: DifficultyData = DifficultyData.new()
	data.power_bonus = 0.25
	assert_almost_eq(mode.power_bonus(0, data), 0.0, 0.0001)
	assert_almost_eq(mode.power_bonus(1, data), 0.12, 0.0001)
	assert_almost_eq(mode.power_bonus(10, data), pow(1.12, 10) - 1.0, 0.0001)
	assert_gt(mode.power_bonus(20, data), 8.0, "각성 20은 ×9 이상")


func test_stage_mode_uses_difficulty_data() -> void:
	var mode: GameMode = load("res://data/modes/stage.tres")
	var data: DifficultyData = DifficultyData.new()
	data.power_bonus = 0.25
	assert_almost_eq(mode.power_bonus(1, data), 0.25, 0.0001)
