extends GutTest
# EnemyAttacker: 추적 → 준비 → 공격 → 쉬기 상태 전환.

var attacker: EnemyAttacker
var dash: EnemyAttack
var slam: EnemyAttack
var slams: Array = []


func _on_slammed(radius: float, damage: int) -> void:
	slams.append([radius, damage])


func before_each() -> void:
	attacker = EnemyAttacker.new()
	attacker.body = Node2D.new()
	attacker.add_child(attacker.body)
	add_child_autofree(attacker)
	attacker.slammed.connect(_on_slammed)
	slams = []
	dash = EnemyAttack.new()
	dash.kind = EnemyAttack.Kind.DASH
	dash.trigger_range = 90.0
	dash.windup_time = 0.5
	dash.recover_time = 0.6
	dash.dash_speed = 300.0
	dash.dash_distance = 120.0
	slam = EnemyAttack.new()
	slam.kind = EnemyAttack.Kind.SLAM
	slam.trigger_range = 40.0
	slam.windup_time = 0.8
	slam.damage = 20
	slam.slam_radius = 45.0


func test_chases_when_far() -> void:
	attacker.reset(dash)
	assert_eq(attacker.update(0.1, Vector2(200, 0), 40.0), Vector2(40, 0))
	assert_eq(attacker._state, EnemyAttacker.State.CHASE)


func test_dash_cycle() -> void:
	attacker.reset(dash)
	assert_eq(attacker.update(0.1, Vector2(80, 0), 40.0), Vector2.ZERO, "가까우면 멈추고 준비")
	assert_eq(attacker._state, EnemyAttacker.State.WINDUP)
	attacker.update(0.5, Vector2(80, 0), 40.0)
	assert_true(attacker.is_dashing())
	# 타깃이 옮겨도 준비 때 정한 방향으로 돌진
	assert_eq(attacker.update(0.1, Vector2(0, 80), 40.0), Vector2(300, 0))
	attacker.update(0.4, Vector2(0, 80), 40.0)
	assert_eq(attacker._state, EnemyAttacker.State.RECOVER, "120px 다 가면 쉬기")
	attacker.update(0.6, Vector2(0, 80), 40.0)
	assert_eq(attacker._state, EnemyAttacker.State.CHASE)


func test_slam_emits_once() -> void:
	attacker.reset(slam)
	attacker.update(0.1, Vector2(30, 0), 25.0)
	attacker.update(0.8, Vector2(30, 0), 25.0)
	assert_eq(slams, [[45.0, 20]])
	assert_eq(attacker._state, EnemyAttacker.State.RECOVER)


func test_no_attack_only_chases() -> void:
	attacker.reset(null)
	assert_eq(attacker.update(0.1, Vector2(10, 0), 40.0), Vector2(40, 0))
	assert_eq(attacker.contact_damage(), 0)


func test_reset_mid_windup() -> void:
	attacker.reset(slam)
	attacker.update(0.1, Vector2(30, 0), 25.0)
	attacker.reset(slam)
	assert_eq(attacker._state, EnemyAttacker.State.CHASE)
	assert_false(attacker._ring.visible)
	assert_eq(attacker.body.scale, Vector2.ONE)
