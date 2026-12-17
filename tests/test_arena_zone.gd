extends GutTest
# 아레나가 zone_changed를 받으면 자기 zone을 갱신한다(예전엔 매개변수가 멤버를 가려서 늘 null이었다). 보스 러시는 맵에 속성 지형이 없다.


func test_arena_keeps_the_zone_it_was_told_about() -> void:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	await get_tree().process_frame
	var water: RoomZone = load("res://data/zones/water.tres")
	Events.zone_changed.emit(water)
	assert_eq(arena.zone, water)
	Events.zone_changed.emit(null)
	assert_null(arena.zone)


func test_boss_rush_places_no_terrain() -> void:
	assert_false(load("res://data/modes/boss_rush.tres").map_terrain)
	assert_true(load("res://data/modes/stage.tres").map_terrain)
