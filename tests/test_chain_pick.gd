extends GutTest


func test_nearest_sorted_and_limited() -> void:
	var pts: Array[Vector2] = [Vector2(50, 0), Vector2(10, 0), Vector2(200, 0), Vector2(30, 0)]
	assert_eq(ChainPick.nearest(Vector2.ZERO, pts, 2, 100.0), [1, 3] as Array[int], "가까운 순 2개")
	assert_eq(ChainPick.nearest(Vector2.ZERO, pts, 10, 100.0), [1, 3, 0] as Array[int], "범위 밖(200)은 뺀다")
	assert_eq(ChainPick.nearest(Vector2.ZERO, pts, 0, 100.0).size(), 0)
	assert_eq(ChainPick.nearest(Vector2.ZERO, [] as Array[Vector2], 3, 100.0).size(), 0)


func test_recoil_backwards_then_stops() -> void:
	var r: SkillRecoil = SkillRecoil.new()
	r.start(0.0, 60.0, 0.15)
	assert_true(r.active())
	var v: Vector2 = r.tick(0.1)
	assert_almost_eq(v.x, -400.0, 0.001, "조준 반대로 거리÷시간")
	r.tick(0.1)
	assert_false(r.active())
	assert_eq(r.tick(0.1), Vector2.ZERO)
	r.start(0.0, 0.0, 0.15)
	assert_false(r.active(), "거리 0이면 안 물러남")


func test_new_skill_data() -> void:
	var chain: SkillData = load("res://data/skills/chain_lightning.tres")
	assert_eq(chain.chain_count, 3)
	assert_true(chain.chain_falloff < 1.0)
	var retreat: SkillData = load("res://data/skills/retreat_shot.tres")
	assert_almost_eq(retreat.recoil_distance, 60.0, 0.001)


func test_spread_hits_nearby_enemies_in_order() -> void:
	var scene: PackedScene = load("res://scenes/enemies/enemy.tscn")
	var data: EnemyData = load("res://data/enemies/charger.tres")
	var enemies: Array[Enemy] = []
	for x in [100.0, 130.0, 170.0, 600.0]:
		var e: Enemy = scene.instantiate()
		e.data = data
		add_child_autofree(e)
		e.global_position = Vector2(x, 100.0)
		enemies.append(e)
	var chain: SkillChain = SkillChain.new()
	add_child_autofree(chain)
	var skill: SkillData = load("res://data/skills/chain_lightning.tres")
	var hit: Array[Enemy] = []
	var hops: Array[int] = []
	await get_tree().physics_frame
	await get_tree().physics_frame
	chain.spread(enemies[0], skill, 2, func(t: Enemy, hop: int) -> void:
		hit.append(t)
		hops.append(hop))
	assert_eq(hit.size(), 2, "범위 안 두 마리에게 튄다(600은 밖)")
	assert_eq(hit[0], enemies[1], "가까운 순")
	assert_eq(hops, [1, 2] as Array[int])
