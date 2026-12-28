extends GutTest

const FIRE: TerrainData = preload("res://data/terrain/fire.tres")
const WATER: TerrainData = preload("res://data/terrain/water.tres")
const LIGHT: TerrainData = preload("res://data/terrain/lightning.tres")


func test_field_picks_nearest_and_ignores_outside() -> void:
	var centers: Array[Vector2] = [Vector2(100, 100), Vector2(150, 100)]
	var kinds: Array[TerrainData] = [FIRE, WATER]
	var field: TerrainField = TerrainField.new(centers, kinds, 40.0)
	assert_eq(field.terrain_at(Vector2(95, 100)), FIRE)
	assert_eq(field.terrain_at(Vector2(145, 100)), WATER)
	assert_null(field.terrain_at(Vector2(400, 400)))


func test_set_zones_replaces_in_place() -> void:
	var field: TerrainField = TerrainField.new()
	assert_null(field.terrain_at(Vector2.ZERO))
	var centers: Array[Vector2] = [Vector2.ZERO]
	var kinds: Array[TerrainData] = [FIRE]
	field.set_zones(centers, kinds, 20.0)
	assert_eq(field.terrain_at(Vector2(5, 0)), FIRE)


func test_fire_terrain_burns_but_fire_enemy_is_immune() -> void:
	var field: TerrainField = TerrainField.new([Vector2.ZERO] as Array[Vector2], [FIRE] as Array[TerrainData], 40.0)
	assert_almost_eq(field.burn_percent_at(Vector2(10, 0)), FIRE.burn_percent, 0.0001)
	assert_gt(FIRE.burn_percent, 0.0)
	assert_eq(field.burn_percent_at(Vector2(10, 0), &"fire"), 0.0)
	assert_eq(field.burn_percent_at(Vector2(200, 0)), 0.0)
	assert_eq(TerrainField.new().burn_percent_at(Vector2.ZERO), 0.0)
	var water: TerrainField = TerrainField.new([Vector2.ZERO] as Array[Vector2], [WATER] as Array[TerrainData], 40.0)
	assert_eq(water.burn_percent_at(Vector2.ZERO), 0.0)


func test_water_terrain_slows_and_lightning_shocks() -> void:
	var water: TerrainField = TerrainField.new([Vector2.ZERO] as Array[Vector2], [WATER] as Array[TerrainData], 40.0)
	assert_almost_eq(water.speed_scale_at(Vector2(10, 0)), 1.0 - WATER.slow, 0.0001)
	assert_lt(water.speed_scale_at(Vector2(10, 0)), 1.0)
	assert_eq(water.speed_scale_at(Vector2(10, 0), &"water"), 1.0, "같은 속성 적은 안 느려짐")
	assert_eq(water.speed_scale_at(Vector2(200, 0)), 1.0, "밖")
	var bolt: TerrainField = TerrainField.new([Vector2.ZERO] as Array[Vector2], [LIGHT] as Array[TerrainData], 40.0)
	assert_not_null(bolt.shock_terrain_at(Vector2(10, 0)))
	assert_null(bolt.shock_terrain_at(Vector2(10, 0), &"lightning"), "같은 속성 적은 감전 안 됨")
	assert_null(water.shock_terrain_at(Vector2(10, 0)), "물 지형엔 감전 없음")


func test_poison_terrain_data_and_immunity() -> void:
	var poison: TerrainData = load("res://data/terrain/poison.tres")
	var field: TerrainField = TerrainField.new([Vector2.ZERO] as Array[Vector2], [poison] as Array[TerrainData], 40.0)
	assert_not_null(field.poison_terrain_at(Vector2(10, 0)))
	assert_null(field.poison_terrain_at(Vector2(10, 0), &"poison"), "독 적은 안 걸림")
	assert_null(field.poison_terrain_at(Vector2(200, 0)), "밖")
	assert_null(TerrainField.new([Vector2.ZERO] as Array[Vector2], [WATER] as Array[TerrainData], 40.0).poison_terrain_at(Vector2(10, 0)), "물 지형엔 독 없음")
	assert_gt(poison.poison_percent, 0.0)


func test_poison_enemies_and_zone_are_registered() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var has_zone: bool = false
	for z in run.zones:
		if z != null and z.element == &"poison":
			has_zone = true
			assert_eq(z.terrain.tag, &"poison")
	assert_true(has_zone, "독 지역이 지역 목록에 있음")
	var wave: WaveData = load("res://data/waves/wave_04.tres")
	var found: bool = false
	for e in wave.entries:
		if e.enemy != null and e.enemy.element == &"poison":
			found = true
	assert_true(found, "웨이브에 독 적이 있음")


func test_earth_terrain_raises_damage_taken_except_earth() -> void:
	var earth: TerrainData = load("res://data/terrain/earth.tres")
	var field: TerrainField = TerrainField.new([Vector2.ZERO] as Array[Vector2], [earth] as Array[TerrainData], 40.0)
	assert_almost_eq(field.damage_taken_scale_at(Vector2(10, 0)), 1.0 + earth.vulnerable, 0.001)
	assert_eq(field.damage_taken_scale_at(Vector2(10, 0), &"earth"), 1.0, "땅 적은 제외")
	assert_eq(field.damage_taken_scale_at(Vector2(200, 0)), 1.0, "밖")
	assert_eq(TerrainField.new([Vector2.ZERO] as Array[Vector2], [WATER] as Array[TerrainData], 40.0).damage_taken_scale_at(Vector2(10, 0)), 1.0)


func test_wind_terrain_pushes_outward_except_wind() -> void:
	var wind: TerrainData = load("res://data/terrain/wind.tres")
	var field: TerrainField = TerrainField.new([Vector2(100, 100)] as Array[Vector2], [wind] as Array[TerrainData], 40.0)
	var push: Vector2 = field.push_at(Vector2(120, 100))
	assert_almost_eq(push.length(), wind.push, 0.001)
	assert_gt(push.x, 0.0, "중심에서 바깥(오른쪽)")
	assert_eq(field.push_at(Vector2(120, 100), &"wind"), Vector2.ZERO, "바람 적은 제외")
	assert_eq(field.push_at(Vector2(100, 100)), Vector2.ZERO, "중심은 0")
	assert_eq(field.push_at(Vector2(300, 100)), Vector2.ZERO, "밖")


func test_earth_and_wind_zones_are_registered() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for tag in [&"earth", &"wind"]:
		var found: bool = false
		for z in run.zones:
			if z != null and z.element == tag:
				found = true
				assert_eq(z.terrain.tag, tag)
		assert_true(found, "%s 지역이 지역 목록에 있음" % tag)


func test_take_damage_returns_what_was_really_taken() -> void:
	var enemy: Enemy = load("res://scenes/enemies/enemy.tscn").instantiate()
	enemy.data = load("res://data/enemies/splitter.tres")
	add_child_autofree(enemy)
	enemy._hp = 1000
	assert_eq(enemy.take_damage(100, Vector2.ZERO), 100)
	var earth: TerrainData = load("res://data/terrain/earth.tres")
	enemy.terrain = TerrainField.new([Vector2.ZERO] as Array[Vector2], [earth] as Array[TerrainData], 40.0)
	var dealt: int = enemy.take_damage(100, Vector2.ZERO)
	assert_eq(dealt, roundi(100 * (1.0 + earth.vulnerable)), "균열 바닥")
	assert_eq(enemy._hp, 1000 - 100 - dealt)


func test_shown_damage_and_life_steal_use_what_was_really_taken() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	var enemy: Enemy = load("res://scenes/enemies/enemy.tscn").instantiate()
	enemy.data = load("res://data/enemies/tank.tres")
	add_child_autofree(enemy)
	enemy._hp = 100000
	var earth: TerrainData = load("res://data/terrain/earth.tres")
	enemy.terrain = TerrainField.new([Vector2.ZERO] as Array[Vector2], [earth] as Array[TerrainData], 40.0)
	player.caster.damage = 100
	watch_signals(Events)
	player.caster._hit.hit(enemy, load("res://data/skills/magic_bolt.tres"))
	var lost: int = 100000 - enemy._hp
	assert_gt(lost, 0)
	assert_eq(get_signal_parameters(Events, "damage_dealt")[0], lost, "화면 숫자")
	assert_eq(get_signal_parameters(Events, "skill_damage_dealt")[0], lost, "흡혈")
