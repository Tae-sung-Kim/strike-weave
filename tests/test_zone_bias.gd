extends GutTest


func _enemy(el: StringName) -> EnemyData:
	var e: EnemyData = EnemyData.new()
	e.element = el
	return e


func _rune(id: StringName) -> ElementData:
	var r: ElementData = ElementData.new()
	r.id = id
	return r


func test_rune_pool_weights_zone_element() -> void:
	var runes: Array[ElementData] = [_rune(&"fire"), _rune(&"water")]
	assert_eq(ZoneBias.rune_pool(runes, &"fire", 3).size(), 4)
	assert_eq(ZoneBias.rune_pool(runes, &"", 3).size(), 2)
	assert_eq(ZoneBias.rune_pool(runes, &"fire", 1).size(), 2)


func test_bias_queue_swaps_only_elemental_enemies() -> void:
	var fire: EnemyData = _enemy(&"fire")
	var water: EnemyData = _enemy(&"water")
	var plain: EnemyData = _enemy(&"")
	var wave: WaveData = WaveData.new()
	for e in [fire, water, plain]:
		var entry: WaveEntry = WaveEntry.new()
		entry.enemy = e
		wave.entries.append(entry)
	var queue: Array[EnemyData] = [water, water, plain]
	var out: Array[EnemyData] = ZoneBias.bias_queue(queue, wave, &"fire", 1.0, RandomNumberGenerator.new())
	assert_eq(out[0], fire)
	assert_eq(out[1], fire)
	assert_eq(out[2], plain)
	var none: Array[EnemyData] = ZoneBias.bias_queue(queue, wave, &"fire", 0.0, RandomNumberGenerator.new())
	assert_eq(none[0], water)


func test_native_enemies_are_buffed_but_not_bosses() -> void:
	var zone: RoomZone = RoomZone.new()
	zone.element = &"fire"
	var fire: EnemyData = EnemyData.new()
	fire.element = &"fire"
	var water: EnemyData = EnemyData.new()
	water.element = &"water"
	var boss: EnemyData = EnemyData.new()
	boss.element = &"fire"
	boss.is_boss = true
	assert_true(ZoneBias.is_native(fire, zone))
	assert_false(ZoneBias.is_native(water, zone))
	assert_false(ZoneBias.is_native(boss, zone))
	assert_false(ZoneBias.is_native(fire, null))
	zone.element = &""
	assert_false(ZoneBias.is_native(EnemyData.new(), zone), "속성 없는 지역·적은 강화 없음")


func test_boss_variant_takes_zone_element_and_leaves_original() -> void:
	var boss: EnemyData = load("res://data/enemies/boss.tres")
	var zone: RoomZone = load("res://data/zones/poison.tres")
	var v: EnemyData = ZoneBias.boss_variant(boss, zone)
	assert_eq(v.element, &"poison")
	assert_ne(v.tint, boss.tint)
	assert_eq(boss.element, &"", "원본 .tres는 그대로")
	assert_true(v.is_boss)
	assert_eq(ZoneBias.boss_variant(boss, null), boss, "지역 없음")
	assert_eq(ZoneBias.boss_variant(v, load("res://data/zones/fire.tres")), v, "이미 속성이 있으면 그대로")
	var plain: EnemyData = load("res://data/enemies/charger.tres")
	assert_eq(ZoneBias.boss_variant(plain, zone), plain, "보스가 아니면 그대로")


func test_boss_variant_adds_zone_attack_to_cycle_only_on_the_copy() -> void:
	var boss: EnemyData = load("res://data/enemies/boss.tres")
	var base_size: int = boss.attack_cycle.size()
	var zone: RoomZone = load("res://data/zones/poison.tres")
	var v: EnemyData = ZoneBias.boss_variant(boss, zone)
	assert_eq(v.attack_cycle.size(), base_size + 1 + zone.boss_attacks_extra.size())
	assert_eq(v.attack_cycle[base_size].kind, EnemyAttack.Kind.PATCH)
	assert_eq(boss.attack_cycle.size(), base_size, "원본은 그대로")
	for name in ["fire", "water", "lightning", "poison", "earth", "wind"]:
		assert_not_null((load("res://data/zones/%s.tres" % name) as RoomZone).boss_attack, name)


func test_terrain_field_add_and_remove_zone() -> void:
	var field: TerrainField = TerrainField.new([] as Array[Vector2], [] as Array[TerrainData], 30.0)
	var fire: TerrainData = load("res://data/terrain/fire.tres")
	field.add_zone(Vector2(10, 10), fire)
	assert_eq(field.terrain_at(Vector2(20, 10)), fire)
	field.remove_zone(Vector2(10, 10), fire)
	assert_null(field.terrain_at(Vector2(20, 10)))


func test_each_element_boss_has_its_own_extra_attack() -> void:
	var kinds: Dictionary = {}
	for name in ["fire", "water", "lightning", "poison", "earth", "wind"]:
		var zone: RoomZone = load("res://data/zones/%s.tres" % name)
		assert_eq(zone.boss_attacks_extra.size(), 1, name)
		kinds[zone.boss_attacks_extra[0].resource_path] = true
	assert_eq(kinds.size(), 6, "속성마다 다른 패턴")
	var boss: EnemyData = load("res://data/enemies/boss.tres")
	var fire: RoomZone = load("res://data/zones/fire.tres")
	var v: EnemyData = ZoneBias.boss_variant(boss, fire)
	assert_eq(v.attack_cycle.size(), boss.attack_cycle.size() + 2, "지형 떨구기 + 속성 패턴")
