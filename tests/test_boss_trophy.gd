extends GutTest
# 보스 전리품: 보스 러시 보스만 낮은 확률로 떨어뜨리는 전용 장신구. 한 판 확률은 각성 단계마다 오르고 최대값(5%)에서 멈춘다.

const RUN: RunData = preload("res://data/waves/run_default.tres")


func test_per_try_matches_run_chance() -> void:
	var p: float = Loot.per_try(0.1, 6)
	assert_almost_eq(1.0 - pow(1.0 - p, 6), 0.1, 0.0001)
	assert_eq(Loot.per_try(0.0, 6), 0.0)
	assert_eq(Loot.per_try(0.1, 0), 0.0)


func test_run_chance_rises_with_tier_and_stops_at_max() -> void:
	var rush: GameMode = load("res://data/modes/boss_rush.tres")
	assert_almost_eq(rush.trophy_run_chance(0), 0.002, 0.00001)
	assert_gt(rush.trophy_run_chance(1), rush.trophy_run_chance(0))
	assert_gt(rush.trophy_run_chance(4), rush.trophy_run_chance(1))
	assert_almost_eq(rush.trophy_run_chance(30), rush.trophy_max_chance, 0.00001)
	assert_true(rush.trophy_max_chance <= 0.1)
	assert_eq(load("res://data/modes/stage.tres").trophy_run_chance(4), 0.0)


func test_three_trophies_one_per_slot_and_split_from_normal() -> void:
	var trophies: Array[AccessoryData] = Loot.accessories_of(RUN.accessories, true)
	assert_eq(trophies.size(), 3)
	var slots: Dictionary = {}
	for t in trophies:
		slots[t.slot] = true
		assert_gt(t.value_max, t.value_min)
		assert_ne(AccessoryBonus.describe(t, {"roll": 0.5, "opts": []}), "")
	assert_eq(slots.size(), 3)
	for a in Loot.accessories_of(RUN.accessories, false):
		assert_false(a.boss_trophy)


func test_only_boss_rush_gives_trophies() -> void:
	assert_true(load("res://data/modes/boss_rush.tres").boss_trophies)
	assert_false(load("res://data/modes/stage.tres").boss_trophies)


func test_trophy_label_has_tag() -> void:
	var t: AccessoryData = Loot.accessories_of(RUN.accessories, true)[0]
	assert_ne(t.label_text(), t.name_text())
	var n: AccessoryData = Loot.accessories_of(RUN.accessories, false)[0]
	assert_eq(n.label_text(), n.name_text())


func test_boss_guard_only_reduces_boss_hits() -> void:
	var health: PlayerHealth = PlayerHealth.new()
	health.boss_guard = 0.2
	var boss: Enemy = Enemy.new()
	boss.data = load("res://data/enemies/boss.tres")
	var grunt: Enemy = Enemy.new()
	grunt.data = load("res://data/enemies/charger.tres")
	assert_almost_eq(health._boss_scale(boss), 0.8, 0.0001)
	assert_eq(health._boss_scale(grunt), 1.0)
	assert_eq(health._boss_scale(null), 1.0)
	health.free()
	boss.free()
	grunt.free()
