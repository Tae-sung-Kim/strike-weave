extends GutTest
# 깊이: 기둥·나무 뒤 가림 판정, 뒤에 누가 있으면 반투명, 불 지형 빛.


func test_hides_only_what_stands_right_behind() -> void:
	var base: Vector2 = Vector2(100, 100)
	assert_true(DepthRules.hides(base, 12.0, 14.0, Vector2(100, 80)))
	assert_false(DepthRules.hides(base, 12.0, 14.0, Vector2(100, 120)), "앞에 있음")
	assert_false(DepthRules.hides(base, 12.0, 14.0, Vector2(130, 80)), "옆으로 벗어남")
	assert_false(DepthRules.hides(base, 12.0, 14.0, Vector2(100, 50)), "멀리 뒤")


func test_arena_sorts_bodies_and_fades_what_hides_the_player() -> void:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(arena.bodies.y_sort_enabled and arena.pool.y_sort_enabled)
	assert_eq(arena.player.get_parent(), arena.bodies)
	arena.zone = load("res://data/zones/fire.tres")
	arena._rebuild_map(WaveData.new())
	var pillar: Pillar
	for n in arena.map_nodes:
		if n is Pillar:
			pillar = n
	assert_eq(pillar.get_parent(), arena.bodies)
	var depth: ArenaDepth
	for n in arena.get_children():
		if n is ArenaDepth:
			depth = n
	arena.player.global_position = pillar.global_position + Vector2(0, -20)
	for i in 5:
		depth._process(0.1)
	assert_almost_eq(pillar.self_modulate.a, depth.hidden_alpha, 0.01)
	arena.player.global_position = pillar.global_position + Vector2(0, 30)
	for i in 5:
		depth._process(0.1)
	assert_almost_eq(pillar.self_modulate.a, 1.0, 0.01)
	assert_eq(depth._glows.size(), 1, "불 지형 하나가 빛난다")
