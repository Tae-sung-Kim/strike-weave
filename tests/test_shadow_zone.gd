extends GutTest


func test_covers_inside_edge_outside() -> void:
	var centers: Array[Vector2] = [Vector2(100, 100), Vector2(300, 100)]
	assert_true(ShadowZone.covers(Vector2(110, 100), centers, 20.0))
	assert_true(ShadowZone.covers(Vector2(120, 100), centers, 20.0), "경계 포함")
	assert_true(ShadowZone.covers(Vector2(300, 115), centers, 20.0), "두 번째 그림자")
	assert_false(ShadowZone.covers(Vector2(200, 100), centers, 20.0))
	assert_false(ShadowZone.covers(Vector2(0, 0), [] as Array[Vector2], 20.0), "그림자 없음")


func test_missed_only_in_shadow_and_below_chance() -> void:
	assert_true(ShadowZone.missed(true, 0.35, 0.1))
	assert_false(ShadowZone.missed(true, 0.35, 0.5))
	assert_false(ShadowZone.missed(false, 0.35, 0.0), "그림자 밖은 안 빗나감")
	assert_false(ShadowZone.missed(true, 0.0, 0.0), "확률 0")


func test_field_never_misses_outside_and_always_with_full_chance() -> void:
	var centers: Array[Vector2] = [Vector2(50, 50)]
	var field: ShadowField = ShadowField.new(centers, 10.0, 1.0)
	assert_true(field.roll_miss(Vector2(55, 50)))
	assert_false(field.roll_miss(Vector2(200, 200)))
	var none: ShadowField = ShadowField.new(centers, 10.0, 0.0)
	assert_false(none.roll_miss(Vector2(55, 50)))


func test_set_zones_replaces_in_place() -> void:
	var first: Array[Vector2] = [Vector2(0, 0)]
	var field: ShadowField = ShadowField.new(first, 10.0, 1.0)
	assert_true(field.covers(Vector2(5, 0)))
	var second: Array[Vector2] = [Vector2(100, 100)]
	field.set_zones(second, 10.0, 1.0)
	assert_false(field.covers(Vector2(5, 0)))
	assert_true(field.covers(Vector2(100, 105)))
