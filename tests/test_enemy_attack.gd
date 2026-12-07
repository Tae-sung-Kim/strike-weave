extends GutTest
# EnemyAttack.shot_dirs: 부채꼴 쏘기 방향.


func test_single_shot_keeps_dir() -> void:
	var a: EnemyAttack = EnemyAttack.new()
	assert_eq(a.shot_dirs(Vector2.RIGHT), [Vector2.RIGHT] as Array[Vector2])


func test_fan_spreads_evenly_around_dir() -> void:
	var a: EnemyAttack = EnemyAttack.new()
	a.shot_count = 5
	a.spread_deg = 60.0
	var dirs: Array[Vector2] = a.shot_dirs(Vector2.RIGHT)
	assert_eq(dirs.size(), 5)
	assert_almost_eq(rad_to_deg(dirs[0].angle()), -30.0, 0.01, "왼쪽 끝")
	assert_almost_eq(rad_to_deg(dirs[2].angle()), 0.0, 0.01, "가운데 = 조준")
	assert_almost_eq(rad_to_deg(dirs[4].angle()), 30.0, 0.01, "오른쪽 끝")


func test_boss_phase_attacks_in_data() -> void:
	var boss: EnemyData = load("res://data/enemies/boss.tres")
	assert_eq(boss.phase_attacks.size(), boss.phase_thresholds.size(), "단계마다 새 공격")


## 보스 단계로 더한 공격은 reset(풀 재사용·사망)에서 사라지고 원본 .tres 배열은 그대로다.
func test_cycle_added_attack_resets_and_keeps_original() -> void:
	var attacker: EnemyAttacker = EnemyAttacker.new()
	attacker.body = Node2D.new()
	add_child_autofree(attacker.body)
	add_child_autofree(attacker)
	var a: EnemyAttack = EnemyAttack.new()
	var b: EnemyAttack = EnemyAttack.new()
	var extra: EnemyAttack = EnemyAttack.new()
	var original: Array[EnemyAttack] = [a, b]
	attacker.reset(null, original)
	attacker.add_cycle_attack(extra)
	assert_eq(attacker._cycle, [a, b, extra] as Array[EnemyAttack], "뒤에 더함")
	assert_eq(original.size(), 2, "원본 그대로")
	attacker.reset(null, original)
	assert_eq(attacker._cycle.size(), 2, "reset이 되돌림")
