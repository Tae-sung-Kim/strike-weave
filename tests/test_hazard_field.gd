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
