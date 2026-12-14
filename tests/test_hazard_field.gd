extends GutTest


func test_slow_inside_puddle_only() -> void:
	var f: HazardField = HazardField.new()
	f.set_zones([Vector2(100, 100)] as Array[Vector2], 26.0, 0.4)
	assert_almost_eq(f.speed_scale_at(Vector2(110, 100)), 0.6, 0.0001, "안")
	assert_almost_eq(f.speed_scale_at(Vector2(200, 100)), 1.0, 0.0001, "밖")
	assert_almost_eq(HazardField.new().speed_scale_at(Vector2.ZERO), 1.0, 0.0001, "웅덩이 없음")


func test_tree_shade_and_withering() -> void:
	var tree: TreeObstacle = (load("res://scenes/arena/tree_obstacle.tscn") as PackedScene).instantiate()
	add_child_autofree(tree)
	tree.setup(10.0, Vector2(14, 10), 22.0)
	tree.global_position = Vector2(100, 100)
	assert_true(tree.shade_covers(Vector2(114, 110)))
	assert_false(tree.shade_covers(Vector2(200, 100)))
	assert_false(tree.used)
	tree.mark_used()
	assert_true(tree.used)


func test_hazard_data_defaults() -> void:
	var d: HazardData = load("res://data/hazards/puddle.tres")
	assert_almost_eq(d.slow, 0.4, 0.0001)
	assert_almost_eq(d.tree_heal_ratio, 0.1, 0.0001)
	assert_true(d.count_max >= d.count_min)


func test_steer_bends_around_puddle_ahead() -> void:
	var zones: Array[Vector2] = [Vector2(100, 0)]
	var out: Vector2 = HazardField.steer_around(Vector2(60, 2), Vector2.RIGHT * 120.0, 20.0, zones, 26.0)
	assert_true(absf(out.x) < 10.0 and out.y > 100.0, "앞이 웅덩이면 접선(옆)으로 꺾는다")
	assert_almost_eq(out.length(), 120.0, 0.001, "길이는 그대로")


func test_steer_keeps_dir_when_clear_or_inside() -> void:
	var zones: Array[Vector2] = [Vector2(100, 0)]
	assert_eq(HazardField.steer_around(Vector2(0, 0), Vector2.RIGHT, 20.0, zones, 26.0), Vector2.RIGHT, "앞이 비었다")
	assert_eq(HazardField.steer_around(Vector2(90, 0), Vector2.RIGHT, 20.0, zones, 26.0), Vector2.RIGHT, "이미 안: 갇히지 않게 그대로")
	assert_eq(HazardField.steer_around(Vector2(60, 0), Vector2.ZERO, 20.0, zones, 26.0), Vector2.ZERO)


func test_steer_goes_straight_when_target_is_in_or_near_puddle() -> void:
	var zones: Array[Vector2] = [Vector2(100, 0)]
	# 목적지(플레이어)가 웅덩이 안이면 돌지 않고 곧장 들어간다.
	assert_eq(HazardField.steer_around(Vector2(60, 2), Vector2.RIGHT * 40.0, 20.0, zones, 26.0), Vector2.RIGHT * 40.0, "목적지가 안")
	# 가장자리 바로 바깥(반지름 26 + 여유 24 이내)이어도 곧장 간다.
	assert_eq(HazardField.steer_around(Vector2(0, 0), Vector2.RIGHT * 70.0, 100.0, zones, 26.0), Vector2.RIGHT * 70.0, "목적지가 가장자리 근처")
