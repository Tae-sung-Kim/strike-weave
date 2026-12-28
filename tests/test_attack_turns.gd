extends GutTest
# 공격 순서: 모인 적이 한꺼번에 공격하지 않는다(EnemyPool, RunData.enemy_attack_*).

var pool: EnemyPool
var target: Node2D


func before_each() -> void:
	pool = add_child_autofree(EnemyPool.new())
	target = add_child_autofree(Node2D.new())


func _spawn(id: String, count: int) -> void:
	for i in count:
		pool.acquire(load("res://data/enemies/%s.tres" % id), Vector2.from_angle(TAU * i / count) * 25.0, target)


## frames 동안 동시에 공격한 적 수의 최대.
func _most_attacking(frames: int) -> int:
	var most: int = 0
	for i in frames:
		await get_tree().physics_frame
		var now: int = 0
		for enemy: Enemy in pool.get_children():
			now += 1 if enemy.attacker.turn_in_use() > 0 else 0
		most = maxi(most, now)
	return most


func test_crowd_attacks_in_turns() -> void:
	_spawn("lightning_blinker", 12)
	assert_eq(await _most_attacking(60), 2, "점멸은 두 몫이라 두 마리까지")


func test_limit_counts_cost() -> void:
	for i in 5:
		pool._turn_wait = 0.0
		assert_true(pool._take_turn(1, null))
	pool._turn_wait = 0.0
	assert_false(pool._take_turn(1, null), "여섯 번째는 기다린다")


func test_gap_between_starts_and_pause_after_dodge() -> void:
	assert_true(pool._take_turn(1, null))
	assert_false(pool._take_turn(1, null), "바로 이어 시작하지 않는다")
	pool._turn_wait = 0.0
	Events.dodge_used.emit(1.0)
	assert_false(pool._take_turn(1, null), "회피한 뒤 숨 돌릴 틈")
	assert_almost_eq(pool._turn_wait, RunManager.run_data().enemy_attack_dodge_pause, 0.001)


func test_boss_ignores_turns() -> void:
	pool._turn_wait = 999.0
	var boss: Enemy = pool.acquire(load("res://data/enemies/boss.tres"), Vector2(20, 0), target)
	var grunt: Enemy = pool.acquire(load("res://data/enemies/charger.tres"), Vector2(-20, 0), target)
	assert_false(boss.attacker.take_turn.is_valid())
	assert_true(grunt.attacker.take_turn.is_valid())


func test_everyone_gets_a_turn() -> void:
	# 사거리가 길어 서로 밀려도 모두 사거리 안에 있다.
	_spawn("shooter", 8)
	var attacked: Dictionary = {}
	for i in 200:
		await get_tree().physics_frame
		for enemy: Enemy in pool.get_children():
			if enemy.attacker.is_winding_up():
				attacked[enemy] = true
	assert_eq(attacked.size(), 8, "먼저 나온 적만 계속 공격하지 않는다")
