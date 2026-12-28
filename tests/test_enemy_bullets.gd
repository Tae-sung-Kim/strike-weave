extends GutTest
# 적 투사체: 속성마다 다른 모양, 웨이브가 끝나거나 방이 바뀌면 사라진다.

const SHOT: EnemyAttack = preload("res://data/enemies/shooter_shot.tres")

var _path: String


func before_each() -> void:
	_path = SaveManager.save_path
	SaveManager.save_path = "user://zz_test_bullets.dat"


func after_each() -> void:
	SaveManager.save_path = _path
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("zz_test_bullets"):
			DirAccess.remove_absolute("user://" + f)


func test_every_element_has_its_own_shape_and_color() -> void:
	var shapes: Array = []
	for element: StringName in [&"", &"fire", &"water", &"lightning", &"earth", &"wind", &"poison"]:
		var look: EnemyBulletLook = autofree(EnemyBulletLook.new())
		var data: EnemyData = EnemyData.new()
		data.element = element
		look.show_for(data)
		assert_false(look._shape in shapes, "모양이 겹치지 않는다 %s" % element)
		assert_false(Geometry2D.triangulate_polygon(look._shape).is_empty(), "그릴 수 있는 도형 %s" % element)
		assert_eq(look._color == look.plain_color, element == &"", "속성 색 %s" % element)
		shapes.append(look._shape)


func test_bullets_vanish_when_the_wave_ends() -> void:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	arena.obstacles = null
	add_child_autofree(arena)
	await wait_physics_frames(2)
	arena.set_physics_process(false)
	var shooter: Enemy = arena.pool.acquire(load("res://data/enemies/shooter.tres"), Vector2(200, 150), arena.player)
	shooter.set_physics_process(false)
	var bolt: Projectile = arena.projectile_pool.acquire(SHOT.projectile_scene)
	bolt.launch(Vector2(200, 100), Vector2.RIGHT, 1.0, 5, 30.0, shooter)
	var mine: Projectile = arena.projectile_pool.acquire(load("res://scenes/projectiles/ice_shard.tscn"))
	mine.launch(Vector2(200, 250), Vector2.RIGHT, 1.0, 5, 30.0)
	arena._wave_active = true
	arena._alive = 0
	arena._queue.clear()
	arena._next = 0
	arena._check_cleared()
	await wait_physics_frames(2)
	assert_null(bolt.get_parent(), "적 투사체는 바로 사라진다")
	assert_not_null(mine.get_parent(), "내 투사체는 마저 날아간다")
	arena._rebuild_map(WaveData.new())
	await wait_physics_frames(2)
	assert_null(mine.get_parent(), "방이 바뀌면 모두 치운다")
