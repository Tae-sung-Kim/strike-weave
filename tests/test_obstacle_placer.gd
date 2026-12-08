extends GutTest

const AREA: Rect2 = Rect2(50, 60, 540, 220)
const CENTER: Vector2 = Vector2(320, 180)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_places_requested_count_inside_area_with_rules() -> void:
	var none: Array[Vector2] = []
	for s in 20:
		var out: Array[Vector2] = ObstaclePlacer.place(6, AREA, CENTER, 70.0, 70.0, none, _rng(s))
		assert_eq(out.size(), 6, "seed %d" % s)
		for i in out.size():
			assert_true(AREA.has_point(out[i]))
			assert_true(out[i].distance_to(CENTER) >= 70.0, "가운데 비움")
			for j in range(i + 1, out.size()):
				assert_true(out[i].distance_to(out[j]) >= 70.0, "간격")


func test_respects_already_taken_positions() -> void:
	var taken: Array[Vector2] = [Vector2(100, 100)]
	for s in 20:
		for p in ObstaclePlacer.place(4, AREA, CENTER, 70.0, 70.0, taken, _rng(s)):
			assert_true(p.distance_to(Vector2(100, 100)) >= 70.0)


func test_gives_fewer_when_no_room() -> void:
	var none: Array[Vector2] = []
	var out: Array[Vector2] = ObstaclePlacer.place(50, Rect2(0, 0, 100, 100), Vector2(-500, -500), 0.0, 90.0, none, _rng(1))
	assert_lt(out.size(), 50)
	assert_eq(ObstaclePlacer.place(0, AREA, CENTER, 70.0, 70.0, none, _rng(1)).size(), 0)
