extends GutTest
# 보스가 까는 속성 지형(Map.drop_patch): 깔고, 시간이 지나면 지우고, 아레나가 먼저 사라져도 오류가 없다.

const FIRE: TerrainData = preload("res://data/terrain/fire.tres")


func before_each() -> void:
	get_tree().paused = false


func after_each() -> void:
	get_tree().paused = false


func _arena() -> Arena:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	# 아레나가 첫 웨이브 지도를 다 만든 뒤에 시작한다(그 전에 깐 지형은 지도 갱신 때 같이 바뀐다).
	await get_tree().process_frame
	await get_tree().process_frame
	arena.zone = load("res://data/zones/fire.tres")
	return arena


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func test_patch_is_added_then_removed_after_its_time() -> void:
	var arena: Arena = await _arena()
	var before: int = arena.terrain.centers.size()
	var nodes_before: int = arena.map_nodes.size()
	arena._map.drop_patch(Vector2(300, 200), 0.2)
	assert_eq(arena.terrain.centers.size(), before + 1)
	assert_eq(arena.terrain.terrain_at(Vector2(300, 200)), FIRE)
	assert_eq(arena.map_nodes.size(), nodes_before + 1)
	await _wait(0.5)
	assert_eq(arena.terrain.centers.size(), before, "시간이 지나면 판정이 사라짐")
	assert_null(arena.terrain.terrain_at(Vector2(300, 200)))


func test_zone_without_terrain_drops_nothing() -> void:
	var arena: Arena = await _arena()
	arena.zone = null
	var before: int = arena.terrain.centers.size()
	arena._map.drop_patch(Vector2(300, 200), 0.1)
	assert_eq(arena.terrain.centers.size(), before)


func test_freed_arena_before_timer_ends_causes_no_error() -> void:
	var arena: Arena = await _arena()
	arena._map.drop_patch(Vector2(300, 200), 0.1)
	arena.free()
	await _wait(0.4)
	assert_true(true, "타이머가 끝나도 오류 없이 지나감(GUT가 엔진 오류를 실패로 센다)")


func test_patch_time_does_not_run_while_paused() -> void:
	var arena: Arena = await _arena()
	var before: int = arena.terrain.centers.size()
	arena._map.drop_patch(Vector2(300, 200), 0.2)
	get_tree().paused = true
	await _wait(0.5)
	assert_eq(arena.terrain.centers.size(), before + 1, "멈춘 동안은 지형이 그대로")
	get_tree().paused = false
	await _wait(0.5)
	assert_eq(arena.terrain.centers.size(), before, "멈춤을 풀면 시간이 가서 사라짐")


func test_telegraph_radius_matches_terrain_radius() -> void:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	var attack: EnemyAttack = load("res://data/enemies/boss_patch.tres")
	assert_eq(attack.slam_radius, arena.terrain_radius, "예고 원과 실제 지형 크기가 같아야 한다")
	arena.free()


func test_map_rebuild_after_patch_expired_causes_no_error() -> void:
	var arena: Arena = await _arena()
	arena._map.drop_patch(Vector2(300, 200), 0.1)
	await _wait(0.5)
	for n in arena.map_nodes:
		assert_true(is_instance_valid(n), "지워진 노드가 목록에 남으면 안 된다")
	arena._rebuild_map(load("res://data/waves/wave_01.tres"))
	assert_true(true, "다음 웨이브 지도 갱신이 오류 없이 지나감(GUT가 엔진 오류를 실패로 센다)")
