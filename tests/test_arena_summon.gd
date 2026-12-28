extends GutTest
# 소환·분열한 적이 비스듬한 방 벽 안에 나오지 않는가(실제 아레나 씬).


func test_summoned_enemies_appear_inside_the_room_shape() -> void:
	var arena: Arena = add_child_autofree(load("res://scenes/arena/arena.tscn").instantiate())
	await wait_process_frames(2)
	arena._shape = (load("res://data/zones/wind.tres") as RoomZone).shape_points
	var before: Array = arena.pool.get_children()
	var attack: EnemyAttack = load("res://data/enemies/splitter_split.tres")
	var points: PackedVector2Array = arena._shape
	for i in points.size():
		arena._on_summon_requested(attack, points[i].lerp(points[(i + 1) % points.size()], 0.5))
	await wait_process_frames(1)
	var made: Array = arena.pool.get_children().filter(func(c: Node) -> bool: return not c in before)
	assert_eq(made.size(), points.size() * attack.summon_count)
	for e: Enemy in made:
		assert_true(RoomShape.contains(points, e.global_position, 9.0), "벽 안 %s" % e.global_position)
