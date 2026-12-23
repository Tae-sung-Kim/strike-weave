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


func test_pull_inside_moves_trapped_point_toward_center() -> void:
	var square: PackedVector2Array = [Vector2(100, 100), Vector2(300, 100), Vector2(300, 300), Vector2(100, 300)]
	assert_eq(RoomShape.pull_inside(square, Vector2(200, 200), 22.0), Vector2(200, 200), "안이면 그대로")
	var out: Vector2 = RoomShape.pull_inside(square, Vector2(10, 350), 22.0)
	assert_true(RoomShape.contains(square, out, 22.0), "벽 밖(왼쪽 아래)이면 안쪽으로")
	assert_eq(RoomShape.pull_inside(PackedVector2Array(), Vector2(10, 350), 22.0), Vector2(10, 350), "모양 없으면 그대로")
