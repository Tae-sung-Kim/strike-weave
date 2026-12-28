extends GutTest
# 바닥 반응(GroundReactor), 빙판 미끄러짐, 손으로 만든 배치 틀.

const FIRE: TerrainData = preload("res://data/terrain/fire.tres")
const WATER: TerrainData = preload("res://data/terrain/water.tres")
const ICE: TerrainData = preload("res://data/terrain/ice.tres")

var _pool: Node2D
var _field: TerrainField
var _reactor: GroundReactor


func before_each() -> void:
	_pool = add_child_autofree(Node2D.new())
	_field = TerrainField.new([] as Array[Vector2], [] as Array[TerrainData], 38.0)
	_reactor = GroundReactor.new()
	_reactor.field = _field
	_reactor.enemies = _pool


func _patch(kind: TerrainData) -> TerrainPatch:
	var patch: TerrainPatch = TerrainPatch.new()
	add_child_autofree(patch)
	patch.setup(kind, 38.0)
	_field.add_zone(Vector2.ZERO, kind)
	return patch


func _enemy(at: Vector2) -> Enemy:
	var enemy: Enemy = (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate()
	enemy.data = load("res://data/enemies/charger.tres")
	enemy.power = 100.0
	_pool.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.position = at
	return enemy


func _touch(patch: TerrainPatch, tag: StringName, at: Vector2 = Vector2.ZERO) -> void:
	_reactor.touch([patch] as Array[Node], [tag] as Array[StringName], at, 10.0, 100)


func test_lightning_on_water_shocks_only_those_standing_in_it() -> void:
	var patch: TerrainPatch = _patch(WATER)
	var inside: Enemy = _enemy(Vector2(20, 0))
	var outside: Enemy = _enemy(Vector2(90, 0))
	_touch(patch, &"lightning")
	assert_true(inside.has_status(StatusEffect.Kind.SHOCK))
	assert_lt(inside._hp, inside.max_hp)
	assert_false(outside.has_status(StatusEffect.Kind.SHOCK))
	assert_eq(outside._hp, outside.max_hp)
	var hp: int = inside._hp
	_touch(patch, &"lightning")
	assert_eq(inside._hp, hp, "쉬는 동안에는 다시 반응하지 않는다")


func test_far_or_unrelated_skill_does_nothing() -> void:
	var patch: TerrainPatch = _patch(WATER)
	_touch(patch, &"lightning", Vector2(100, 0))
	_touch(patch, &"poison")
	assert_false(patch.resting)


func test_ice_turns_water_into_ice_and_back() -> void:
	var patch: TerrainPatch = _patch(WATER)
	_touch(patch, &"ice")
	assert_eq(_field.terrain_at(Vector2.ZERO), ICE)
	assert_eq(patch.kind, ICE)
	assert_lt(_field.brake_scale_at(Vector2.ZERO), 0.5, "미끄러진다")
	assert_eq(_field.brake_scale_at(Vector2.ZERO, &"ice"), 1.0)
	_reactor._restore(patch, WATER, false)
	assert_eq(_field.terrain_at(Vector2.ZERO), WATER)
	assert_eq(_field.centers.size(), 1)
	assert_false(patch.resting)


func test_fire_and_water_vanish_in_steam_then_return() -> void:
	for pair: Array in [[FIRE, &"water"], [WATER, &"fire"]]:
		_field.set_zones([] as Array[Vector2], [] as Array[TerrainData], 38.0)
		var patch: TerrainPatch = _patch(pair[0])
		var enemy: Enemy = _enemy(Vector2(5, 0))
		_touch(patch, pair[1])
		assert_lt(enemy._hp, enemy.max_hp)
		assert_null(_field.terrain_at(Vector2.ZERO), "사라져 있다")
		_reactor._restore(patch, pair[0], true)
		assert_eq(_field.terrain_at(Vector2.ZERO), pair[0])


func test_overlapping_patches_hurt_once() -> void:
	var patches: Array[Node] = [_patch(FIRE), _patch(FIRE)]
	var enemy: Enemy = _enemy(Vector2.ZERO)
	_reactor.touch(patches, [&"water"] as Array[StringName], Vector2.ZERO, 10.0, 100)
	assert_eq(enemy._hp, enemy.max_hp - 80)


func test_boss_takes_damage_but_no_status() -> void:
	var patch: TerrainPatch = _patch(WATER)
	var boss: Enemy = _enemy(Vector2.ZERO)
	boss.data = boss.data.duplicate()
	boss.data.is_boss = true
	_touch(patch, &"lightning")
	assert_false(boss.has_status(StatusEffect.Kind.SHOCK))
	assert_lt(boss._hp, boss.max_hp)


func test_every_terrain_marks_enemies_or_shocks() -> void:
	for id: String in ["fire", "water", "earth", "wind", "poison"]:
		assert_true((load("res://data/terrain/%s.tres" % id) as TerrainData).enemy_status is StatusEffect, id)
	assert_gt((load("res://data/terrain/lightning.tres") as TerrainData).shock_interval, 0.0)


func test_patterns_leave_room_to_walk() -> void:
	var layout: ObstacleLayout = load("res://data/maps/pillars_basic.tres")
	assert_between(layout.patterns.size(), 6, 8)
	for pattern in layout.patterns:
		for flip in 4:
			var spots: Array[Vector2] = [ObstaclePattern.flipped(pattern.tree, layout.area, flip & 1, flip & 2)]
			for p in pattern.pillars:
				spots.append(ObstaclePattern.flipped(p, layout.area, flip & 1, flip & 2))
			for i in spots.size():
				assert_true(layout.area.has_point(spots[i]), "영역 안 %s" % spots[i])
				for j in range(i + 1, spots.size()):
					assert_gt(spots[i].distance_to(spots[j]), 60.0, "사이로 지나갈 수 있다 %s %s" % [spots[i], spots[j]])


func test_rooms_get_obstacles_and_terrain_in_every_zone() -> void:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	var wave: WaveData = WaveData.new()
	var missing: int = 0
	for id: String in ["fire", "water", "lightning", "earth", "wind", "poison"]:
		arena.zone = load("res://data/zones/%s.tres" % id)
		for i in 15:
			arena._first_room = i == 0
			arena._rebuild_map(wave)
			if arena.terrain.centers.is_empty():
				missing += 1
			else:
				assert_eq(arena.terrain.kinds[0], arena.zone.terrain, "첫 지형은 지역 지형")
			var pillars: int = 0
			var trees: int = 0
			for n in arena.map_nodes:
				pillars += int(n is Pillar)
				trees += int(n is TreeObstacle)
			assert_gt(pillars, 1, "%s 기둥" % id)
			if i == 0:
				assert_eq(trees, 0, "첫 방은 나무 없음")
	assert_eq(missing, 0, "지형이 빠진 방")
