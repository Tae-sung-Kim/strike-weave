extends GutTest

const ZONES: Array[RoomZone] = [preload("res://data/zones/fire.tres"), preload("res://data/zones/water.tres"), preload("res://data/zones/lightning.tres")]


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_default_zones_have_terrain_and_texts() -> void:
	for z in ZONES:
		assert_not_null(z.terrain)
		assert_ne(z.display_name, "")


func test_next_zone_differs_from_current() -> void:
	for s in 20:
		var next: RoomZone = RoomPick.next_zone(ZONES, ZONES[0], _rng(s))
		assert_ne(next, ZONES[0])
		assert_true(next in ZONES)
	var one: Array[RoomZone] = [ZONES[0]]
	assert_eq(RoomPick.next_zone(one, ZONES[0], _rng(1)), ZONES[0], "하나뿐이면 그대로")
	var none: Array[RoomZone] = []
	assert_null(RoomPick.next_zone(none, null, _rng(1)))
