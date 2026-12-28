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


## 강화하면 보스 체력만 늘고 공격력은 그대로. 단계가 오르면 공격력은 체력보다 천천히 오른다.
func test_enemy_attack_grows_slower_and_ignores_weapon_level() -> void:
	var data: Dictionary = SaveManager.data
	var mode: int = RunManager.selected_mode
	SaveManager.data = SaveData.defaults()
	SaveManager.data["weapon_levels"] = {"default": 13}
	RunManager.selected_mode = RunManager.MODES.find(load("res://data/modes/boss_rush.tres"))
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	assert_almost_eq(player.enemy_power, 3.6, 0.001, "보스 체력은 무기와 같은 비율")
	assert_almost_eq(player.health.enemy_power, 1.0, 0.001, "강화했다고 더 아프지 않다")
	RunManager.selected_mode = RunManager.MODES.find(load("res://data/modes/stage.tres"))
	var stage: float = StageGen.power(20, RunManager.mode().stage_spec)
	player.set_enemy_depth(stage)
	assert_almost_eq(player.health.enemy_power, 1.0 + (stage - 1.0) * RunManager.run_data().enemy_attack_growth, 0.001)
	player.health._hp = 100
	player.health.take_hit(20, Vector2.ZERO)
	assert_eq(player.health._hp, 100 - roundi(20 * (1.0 + (stage - 1.0) * RunManager.run_data().enemy_attack_growth)), "20단계 내려찍기")
	player.set_enemy_depth(StageGen.power(60, RunManager.mode().stage_spec))
	assert_almost_eq(player.health.enemy_power, 1.6, 0.001, "깊은 단계에서는 공격력이 더 오르지 않는다")
	RunManager.selected_mode = mode
	SaveManager.data = data
