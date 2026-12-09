extends GutTest

const BOUNDS: Rect2 = Rect2(0, 0, 640, 360)
var OCTAGON: PackedVector2Array = PackedVector2Array([Vector2(94, 24), Vector2(546, 24), Vector2(616, 94), Vector2(616, 266), Vector2(546, 336), Vector2(94, 336), Vector2(24, 266), Vector2(24, 94)])



func _shoelace(poly: PackedVector2Array) -> float:
	var s: float = 0.0
	for i in poly.size():
		s += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(s) / 2.0


func test_no_shape_means_no_walls() -> void:
	assert_eq(RoomShape.wall_polygons(BOUNDS, PackedVector2Array()).size(), 0)
	assert_true(RoomShape.contains(PackedVector2Array(), Vector2(5, 5)))


func test_walls_fill_outside_of_shape() -> void:
	var walls: Array[PackedVector2Array] = RoomShape.wall_polygons(BOUNDS, OCTAGON)
	var total: float = 0.0
	for w in walls:
		total += _shoelace(w)
	assert_almost_eq(total, BOUNDS.get_area() - _shoelace(OCTAGON), 1.0, "벽 면적 = 전체 - 모양")
	assert_gt(walls.size(), 0)


func test_contains_and_margin() -> void:
	assert_true(RoomShape.contains(OCTAGON, Vector2(320, 180)))
	assert_false(RoomShape.contains(OCTAGON, Vector2(30, 30)), "깎인 모서리는 밖")
	assert_false(RoomShape.contains(OCTAGON, Vector2(320, 30), 22.0), "벽에 너무 가까움")
	assert_true(RoomShape.contains(OCTAGON, Vector2(320, 60), 22.0))


func test_edge_points_stay_inside() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 50:
		assert_true(RoomShape.contains(OCTAGON, RoomShape.edge_point(OCTAGON, 12.0, rng)), "스폰 지점은 모양 안")
