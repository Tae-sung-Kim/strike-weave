extends GutTest

var rush: GameMode = load("res://data/modes/boss_rush.tres")
var zones: Array[RoomZone] = RunManager.RUN.zones


func test_low_awakening_keeps_base_bosses() -> void:
	for tier in rush.awaken_mixed_from:
		for i in rush.waves.size():
			assert_null(AwakenBoss.zone_for(rush, tier, i, zones))


func test_mixed_band_changes_half_and_flips_each_tier() -> void:
	var t: int = rush.awaken_mixed_from
	var a: Array = range(rush.waves.size()).filter(func(i: int) -> bool: return AwakenBoss.zone_for(rush, t, i, zones) != null)
	var b: Array = range(rush.waves.size()).filter(func(i: int) -> bool: return AwakenBoss.zone_for(rush, t + 1, i, zones) != null)
	assert_eq(a.size(), rush.waves.size() / 2)
	assert_ne(a, b, "다음 각성은 다른 보스가 변종")


func test_full_band_all_variants_and_lineup_changes() -> void:
	var t: int = rush.awaken_full_from
	for i in rush.waves.size():
		assert_not_null(AwakenBoss.zone_for(rush, t, i, zones))
	assert_ne(AwakenBoss.zone_for(rush, t, 0, zones), AwakenBoss.zone_for(rush, t + 1, 0, zones), "각성마다 속성이 돈다")
	assert_not_null(AwakenBoss.zone_for(rush, 25, 0, zones), "10을 넘는 각성도 동작")


func test_variant_gets_element_and_extra_attack() -> void:
	var boss: EnemyData = StageGen.boss_of(rush.waves[0])
	var zone: RoomZone = AwakenBoss.zone_for(rush, rush.awaken_full_from, 0, zones)
	var variant: EnemyData = ZoneBias.boss_variant(boss, zone)
	assert_eq(variant.element, zone.element)
	assert_gt(variant.attack_cycle.size(), boss.attack_cycle.size())
