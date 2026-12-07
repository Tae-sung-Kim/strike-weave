extends GutTest
# Difficulty 규칙과 세이브 v9 변환, 기본 단계 목록.


func test_unlocked_after_only_on_victory_at_top_tier() -> void:
	assert_eq(Difficulty.unlocked_after(0, 0, 5, true), 1, "맨 위 단계를 이기면 다음이 열림")
	assert_eq(Difficulty.unlocked_after(2, 2, 5, false), 2, "지면 그대로")
	assert_eq(Difficulty.unlocked_after(3, 1, 5, true), 3, "낮은 단계 승리는 안 올림")
	assert_eq(Difficulty.unlocked_after(4, 4, 5, true), 4, "목록 끝을 넘지 않음")


func test_clamp_tier() -> void:
	assert_eq(Difficulty.clamp_tier(9, 5), 4)
	assert_eq(Difficulty.clamp_tier(-1, 5), 0)
	assert_eq(Difficulty.clamp_tier(3, 0), 0)


func test_default_tiers_grow() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_eq(run.difficulties.size(), 5)
	assert_eq(run.difficulties[0].power_bonus, 0.0)
	assert_eq(run.difficulties[0].reward_scale, 1.0)
	for i in range(1, run.difficulties.size()):
		assert_gt(run.difficulties[i].power_bonus, run.difficulties[i - 1].power_bonus)
		assert_gt(run.difficulties[i].reward_scale, run.difficulties[i - 1].reward_scale)


func test_migrate_tiers() -> void:
	var out: Dictionary = SaveData.migrate({"version": 8})
	assert_eq(out["unlocked_tier"], 0)
	assert_eq(out["selected_tier"], 0)
	var odd: Dictionary = SaveData.migrate({"unlocked_tier": 2, "selected_tier": 7})
	assert_eq(odd["selected_tier"], 2, "고른 단계는 열린 단계를 넘지 못함")
