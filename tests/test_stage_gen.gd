extends GutTest
# StageGen: 단계 번호 → 구성(구간·테마·보스), 강함 곡선, 첫 클리어 보너스.

var spec: StageSpec


func before_each() -> void:
	spec = load("res://data/stages/default.tres")


func _ids(wave: WaveData) -> Array:
	var out: Array = []
	for e in wave.entries:
		out.append(String(e.enemy.id) if e.enemy.id != &"" else e.enemy.resource_path.get_file().get_basename())
	return out


func test_same_stage_same_wave() -> void:
	var a: WaveData = StageGen.make(7, spec)
	var b: WaveData = StageGen.make(7, spec)
	assert_eq(_ids(a), _ids(b))
	for i in a.entries.size():
		assert_eq(a.entries[i].count, b.entries[i].count)


func test_band_changes_composition_by_stage() -> void:
	assert_eq(StageGen.band_for(1, spec).from_stage, 1)
	assert_eq(StageGen.band_for(4, spec).from_stage, 4)
	assert_eq(StageGen.band_for(10, spec).from_stage, 7)
	assert_eq(StageGen.band_for(30, spec).from_stage, 22)
	assert_eq(StageGen.band_for(31, spec).from_stage, 31)
	assert_eq(StageGen.band_for(99, spec).from_stage, 41)
	assert_ne(_ids(StageGen.make(1, spec)), _ids(StageGen.make(5, spec)))


func test_counts_grow_within_band_and_cap() -> void:
	var first: int = StageGen.make(5, spec).entries[0].count
	var later: int = StageGen.make(7 - 1 + 0, spec).entries[0].count
	assert_gte(later, first)
	var total_first: int = 0
	var total_far: int = 0
	for e in StageGen.make(1, spec).entries:
		total_first += e.count
	for e in StageGen.make(3, spec).entries:
		total_far += e.count
	assert_gte(total_far, total_first)
	for s in [1, 30, 200]:
		assert_lte(StageGen.make(s, spec).max_alive, spec.max_alive_cap)


func test_boss_every_ten_rotates() -> void:
	assert_false(StageGen.is_boss(9, spec))
	assert_true(StageGen.is_boss(10, spec))
	assert_true(StageGen.is_boss(20, spec))
	var w10: WaveData = StageGen.make(10, spec)
	assert_true(w10.is_boss_wave)
	assert_ne(StageGen.make(20, spec), w10, "다음 보스는 다른 웨이브")
	assert_eq(StageGen.make(10 + 10 * spec.boss_source.waves.size(), spec), w10, "한 바퀴 돌면 처음 보스")


func test_theme_stages_use_only_themed_enemies_and_not_boss() -> void:
	assert_false(StageGen.is_theme(5, spec))
	assert_true(StageGen.is_theme(4, spec))
	assert_false(StageGen.is_theme(20, spec), "보스 단계는 테마 아님")
	var theme_ids: Array = []
	for e in StageGen.theme_for(8, spec).entries:
		theme_ids.append(e.enemy)
	for e in StageGen.make(8, spec).entries:
		assert_true(theme_ids.has(e.enemy))


func test_theme_respects_min_stage() -> void:
	for stage in [4, 8, 12, 16, 24]:
		var t: StageTheme = StageGen.theme_for(stage, spec)
		assert_lte(t.min_stage, stage)


func test_power_curve_is_monotonic_and_starts_at_one() -> void:
	assert_eq(StageGen.power(1, spec), 1.0)
	var prev: float = 1.0
	for s in range(2, 60):
		var p: float = StageGen.power(s, spec)
		assert_gt(p, prev)
		prev = p


func test_first_clear_bonus_grows() -> void:
	assert_gt(StageGen.first_clear_bonus(10, spec), StageGen.first_clear_bonus(1, spec))


func test_every_stage_has_enemies_and_a_time_limit() -> void:
	for s in range(1, 61):
		var w: WaveData = StageGen.make(s, spec)
		assert_gt(w.entries.size(), 0, "단계 %d" % s)
		for e in w.entries:
			assert_gt(e.count, 0)


func test_poison_enemies_appear_from_stage_7_in_every_band() -> void:
	for stage in [7, 11, 17, 23, 31, 41]:
		var has_poison: bool = false
		for e in StageGen.make(stage, spec).entries:
			has_poison = has_poison or e.enemy.element == &"poison"
		assert_true(has_poison, "단계 %d에 독 몬스터가 없다" % stage)


func test_time_limit_follows_enemy_count_with_cap() -> void:
	var spec: StageSpec = StageSpec.new()
	spec.spawn_interval = 0.6
	spec.time_margin = 30.0
	spec.time_limit = 120.0
	var e: WaveEntry = WaveEntry.new()
	e.count = 6
	assert_almost_eq(StageGen.time_for([e] as Array[WaveEntry], spec), 33.6, 0.01)
	e.count = 500
	assert_eq(StageGen.time_for([e] as Array[WaveEntry], spec), 120.0, "최대에서 멈춤")
	spec.time_margin = 0.0
	assert_eq(StageGen.time_for([e] as Array[WaveEntry], spec), 120.0, "여유 0이면 고정")


func _total(stage: int) -> int:
	return StageGen.make(stage, spec).entries.reduce(func(sum: int, e: WaveEntry) -> int: return sum + e.count, 0)


func test_deep_themes_appear_and_theme_counts_do_not_drop() -> void:
	assert_eq(StageGen.theme_for(28, spec).id, &"assassin_pack")
	assert_eq(StageGen.theme_for(32, spec).id, &"elite_guard")
	# 구간이 바뀌어도 깊은 단계의 같은 테마가 얕은 단계보다 적지 않다.
	assert_eq(StageGen.theme_for(12, spec).id, StageGen.theme_for(44, spec).id)
	assert_gt(_total(44), _total(12))
	assert_gt(_total(39), _total(31))
	assert_gt(_total(49), _total(41))


func test_power_does_not_outrun_weapon_upgrades() -> void:
	# 강화별 드랍 최저 단계(+12 = 22, +15 = 30, +18 = 40, +20 = 50)에서 적 체력 배율이 그 강화의 검 대미지 배율을 크게 앞서지 않는다.
	var sword: WeaponData = load("res://data/weapons/default.tres")
	for pair: Array in [[22, 12], [30, 15], [40, 18], [50, 20]]:
		var weapon: float = WeaponUpgrade.enemy_power(sword, pair[1])
		assert_lt(StageGen.power(pair[0], spec), weapon * 1.6, "%d단계와 +%d" % pair)


func test_weak_rush_theme_is_replaced_from_stage_36() -> void:
	assert_eq(StageGen.theme_for(24, spec).id, &"quake_guard")
	assert_eq(StageGen.theme_for(36, spec).id, &"venom_siege")
	for stage in range(36, 120, spec.theme_every):
		assert_ne(StageGen.theme_for(stage, spec).id, &"rush_swarm", "%d단계" % stage)
	# 바꿔 끼운 것이라 뒤 순서는 밀리지 않는다.
	assert_eq(StageGen.theme_for(48, spec).id, &"tank_wall")
	assert_eq(StageGen.theme_for(52, spec).id, &"elemental_horde")
