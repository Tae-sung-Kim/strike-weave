extends GutTest
# 나무 그림자 회복: 기다릴수록 커지고 한 번만 쓴다.

const DATA: HazardData = preload("res://data/hazards/default.tres")

var _healed: Array[float] = []


func _on_heal(ratio: float) -> void:
	_healed.append(ratio)


func before_each() -> void:
	_healed.clear()
	Events.player_heal_granted.connect(_on_heal)


func after_each() -> void:
	Events.player_heal_granted.disconnect(_on_heal)


func _tree() -> TreeObstacle:
	var tree: TreeObstacle = (load("res://scenes/arena/tree_obstacle.tscn") as PackedScene).instantiate()
	add_child_autofree(tree)
	tree.setup(10.0, Vector2(14, 10), 22.0)
	tree.global_position = Vector2(100, 100)
	return tree


func _hazards(tree: TreeObstacle) -> MapHazards:
	var hazards: MapHazards = add_child_autofree(MapHazards.new())
	hazards.set_physics_process(false)
	hazards.player = add_child_autofree(Node2D.new())
	hazards.player.global_position = Vector2(400, 100)
	hazards.set_trees([tree] as Array[TreeObstacle])
	return hazards


func test_tree_shade_and_withering() -> void:
	var tree: TreeObstacle = _tree()
	assert_true(tree.shade_covers(Vector2(114, 110)))
	assert_false(tree.shade_covers(Vector2(200, 100)))
	assert_false(tree.used)
	tree.mark_used()
	assert_true(tree.used)


func test_heal_grows_while_waiting_and_is_used_once() -> void:
	var tree: TreeObstacle = _tree()
	var hazards: MapHazards = _hazards(tree)
	hazards._physics_process(DATA.tree_grow_time * 2.0)
	assert_eq(_healed.size(), 0, "멀리 있으면 회복 없음")
	hazards.player.global_position = Vector2(114, 110)
	hazards._physics_process(0.0)
	hazards._physics_process(0.0)
	assert_eq(_healed.size(), 1)
	assert_almost_eq(_healed[0], DATA.tree_heal_max, 0.001)


func test_early_heal_is_small() -> void:
	var tree: TreeObstacle = _tree()
	var hazards: MapHazards = _hazards(tree)
	hazards.player.global_position = Vector2(114, 110)
	hazards._physics_process(0.0)
	assert_almost_eq(_healed[0], DATA.tree_heal_min, 0.001)
