extends GutTest
# ReactionEffects: 같은 프레임에 같은 적에게 겹치는 이펙트는 한 번만 그리고, 대미지는 그대로 다 들어간다.


func test_same_effect_on_one_enemy_shows_once_per_frame() -> void:
	var enemies: Array[Enemy] = []
	for i in 3:
		var enemy: Enemy = load("res://scenes/enemies/enemy.tscn").instantiate()
		enemy.data = load("res://data/enemies/tank.tres")
		add_child_autofree(enemy)
		enemy.global_position = Vector2(100 + i * 5, 100)
		enemies.append(enemy)
	await wait_physics_frames(2)
	var pool: EffectPool = add_child_autofree(EffectPool.new())
	var rule: ReactionRule = ReactionRule.new()
	# 붙은 적들은 서로 밀려난다. 밀려나도 닿게 넉넉히.
	rule.radius = 200.0
	rule.splash_ratio = 1.0
	rule.target_effect = load("res://scenes/effects/fire_hit.tscn")
	watch_signals(Events)
	# 셋을 한꺼번에 맞힘: 튀는 대미지는 3 × 2번, 이펙트는 적마다 한 번.
	for enemy in enemies:
		ReactionEffects.apply(rule, enemy, 1, enemy.get_world_2d(), 2, pool)
	assert_signal_emit_count(Events, "damage_dealt", 6, "대미지는 줄지 않음")
	assert_eq(pool.get_child_count(), 3, "이펙트는 적마다 하나")
	# 겹침은 화면 프레임으로 가린다(PC가 바쁘면 물리 프레임 여러 번이 한 화면 프레임에 돈다).
	await get_tree().process_frame
	await get_tree().process_frame
	ReactionEffects.apply(rule, enemies[0], 1, enemies[0].get_world_2d(), 2, pool)
	assert_signal_emit_count(Events, "damage_dealt", 8)
	assert_eq(pool.get_child_count(), 5, "다음 타격에는 다시 그림")
