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
