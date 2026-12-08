extends GutTest
# 맵 장애물(기둥): 몸과 적 투사체는 막고 플레이어 투사체는 통과하는 충돌 규칙, 배치 데이터.

const OBSTACLE_BIT: int = 32


func _root_mask(path: String) -> int:
	var node: Node = (load(path) as PackedScene).instantiate()
	var mask: int = node.get("collision_mask")
	node.free()
	return mask


func test_bodies_and_enemy_bullets_are_blocked() -> void:
	assert_ne(_root_mask("res://scenes/player/player.tscn") & OBSTACLE_BIT, 0, "플레이어 몸")
	assert_ne(_root_mask("res://scenes/enemies/enemy.tscn") & OBSTACLE_BIT, 0, "적 몸")
	assert_ne(_root_mask("res://scenes/projectiles/enemy_bullet.tscn") & OBSTACLE_BIT, 0, "적 투사체")


func test_player_projectiles_pass_through() -> void:
	for path in ["dagger", "magic_bolt", "sword_wave", "frost_wave"]:
		assert_eq(_root_mask("res://scenes/projectiles/%s.tscn" % path) & OBSTACLE_BIT, 0, "%s는 통과" % path)


func test_pillar_is_on_obstacle_layer_and_sets_radius() -> void:
	var pillar: Pillar = (load("res://scenes/arena/pillar.tscn") as PackedScene).instantiate() as Pillar
	add_child_autofree(pillar)
	pillar.setup(9.0)
	assert_eq(pillar.collision_layer, OBSTACLE_BIT)
	assert_eq(pillar.collision_mask, 0)
	assert_eq((pillar.get_node("CollisionShape2D").shape as CircleShape2D).radius, 9.0)


func test_default_layout_keeps_center_clear() -> void:
	var layout: ObstacleLayout = load("res://data/maps/pillars_basic.tres")
	assert_eq(layout.positions.size(), 4)
	for p in layout.positions:
		assert_gt(p.distance_to(Vector2(320, 180)), 60.0 + layout.radius, "플레이어 시작 자리를 비운다")


func test_tree_is_on_obstacle_layer_and_sets_radius() -> void:
	var tree: TreeObstacle = (load("res://scenes/arena/tree_obstacle.tscn") as PackedScene).instantiate() as TreeObstacle
	add_child_autofree(tree)
	tree.setup(8.0, Vector2(10, 5), 20.0)
	assert_eq(tree.collision_layer, OBSTACLE_BIT)
	assert_eq(tree.collision_mask, 0)
	assert_eq((tree.get_node("CollisionShape2D").shape as CircleShape2D).radius, 8.0)


func test_default_trees_keep_center_clear() -> void:
	var layout: ObstacleLayout = load("res://data/maps/pillars_basic.tres")
	assert_eq(layout.tree_positions.size(), 2)
	for p in layout.tree_positions:
		assert_gt(p.distance_to(Vector2(320, 180)), 60.0 + layout.tree_radius)
