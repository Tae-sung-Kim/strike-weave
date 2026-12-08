extends GutTest

const MODE: GameMode = preload("res://data/modes/endless.tres")
const RUN: RunData = preload("res://data/waves/run_default.tres")


func _normal() -> Array[WaveData]:
	var out: Array[WaveData] = []
	for w in RUN.waves:
		if not w.is_boss_wave:
			out.append(w)
	return out


func test_boss_every_fifth() -> void:
	assert_false(EndlessWave.is_boss(3, 5))
	assert_true(EndlessWave.is_boss(4, 5))
	assert_true(EndlessWave.is_boss(9, 5))
	assert_false(EndlessWave.is_boss(4, 0))


func test_boss_waves_cycle_through_source() -> void:
	var first: WaveData = EndlessWave.make(4, _normal(), MODE)
	assert_true(first.is_boss_wave)
	assert_eq(first, MODE.endless_boss_source.waves[0])
	assert_eq(EndlessWave.make(9, _normal(), MODE), MODE.endless_boss_source.waves[1])


func test_normal_wave_grows_without_touching_source() -> void:
	var normal: Array[WaveData] = _normal()
	var base_count: int = normal[0].entries[0].count
	var deep: WaveData = EndlessWave.make(30, normal, MODE)
	assert_gt(deep.entries[0].count, base_count)
	assert_eq(normal[0].entries[0].count, base_count)
	assert_eq(deep.time_limit, 0.0)
	assert_true(deep.max_alive <= MODE.endless_max_alive_cap)


func test_power_and_depth_bonus() -> void:
	assert_eq(EndlessWave.power(0, 0.04), 1.0)
	assert_almost_eq(EndlessWave.power(10, 0.04), 1.4, 0.001)
	assert_eq(EndlessWave.depth_bonus(6, 6, 4), 0)
	assert_eq(EndlessWave.depth_bonus(9, 6, 4), 24)
	assert_eq(EndlessWave.depth_bonus(3, 6, 4), 0)
