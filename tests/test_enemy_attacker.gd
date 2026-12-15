extends GutTest
# EnemyAttacker: 추적 → 준비 → 공격 → 쉬기 상태 전환.

var attacker: EnemyAttacker
var dash: EnemyAttack
var slam: EnemyAttack
var slams: Array = []
var shots: Array = []


func _on_slammed(radius: float, damage: int) -> void:
	slams.append([radius, damage])


func _on_shot(dir: Vector2, _attack: EnemyAttack) -> void:
	shots.append(dir)


func before_each() -> void:
	attacker = EnemyAttacker.new()
	attacker.body = Node2D.new()
	attacker.add_child(attacker.body)
	add_child_autofree(attacker)
	attacker.slammed.connect(_on_slammed)
	attacker.shot.connect(_on_shot)
	slams = []
	shots = []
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


func test_shoot_fires_once_toward_windup_direction() -> void:
	var shoot: EnemyAttack = EnemyAttack.new()
	shoot.kind = EnemyAttack.Kind.SHOOT
	shoot.trigger_range = 120.0
	shoot.windup_time = 0.6
	shoot.recover_time = 1.5
	attacker.reset(shoot)
	assert_eq(attacker.update(0.1, Vector2(100, 0), 35.0), Vector2.ZERO, "사거리 안이면 멈춤")
	assert_true(attacker._line.visible, "예고 선")
	attacker.update(0.6, Vector2(0, 100), 35.0)
	assert_eq(shots, [Vector2(1, 0)], "예고 때 방향으로 한 발")
	assert_eq(attacker._state, EnemyAttacker.State.RECOVER)
	assert_eq(attacker.contact_damage(), 0)


func test_ring_and_summon_cycle() -> void:
	var ring: EnemyAttack = EnemyAttack.new()
	ring.kind = EnemyAttack.Kind.RING
	ring.trigger_range = 100.0
	ring.windup_time = 0.5
	ring.recover_time = 0.5
	ring.ring_count = 4
	var summon: EnemyAttack = EnemyAttack.new()
	summon.kind = EnemyAttack.Kind.SUMMON
	summon.trigger_range = 100.0
	summon.windup_time = 0.5
	summon.recover_time = 0.5
	var summons: Array = []
	attacker.summoned.connect(func(a: EnemyAttack) -> void: summons.append(a))
	var cycle: Array[EnemyAttack] = [ring, summon]
	attacker.reset(null, cycle)
	attacker.update(0.1, Vector2(50, 0), 30.0)
	assert_true(attacker._ring.visible, "원형 탄도 원으로 예고")
	attacker.update(0.5, Vector2(50, 0), 30.0)
	assert_eq(shots.size(), 4, "사방 4발")
	assert_almost_eq(shots[1].angle(), PI / 2.0, 0.001)
	attacker.update(0.5, Vector2(50, 0), 30.0)
	assert_eq(attacker._attack, summon, "쉬기가 끝나면 다음 공격")
	attacker.update(0.1, Vector2(50, 0), 30.0)
	attacker.update(0.5, Vector2(50, 0), 30.0)
	assert_eq(summons, [summon])
	attacker.update(0.5, Vector2(50, 0), 30.0)
	assert_eq(attacker._attack, ring, "처음으로 돌아감")


func test_speed_scale_shortens_windup() -> void:
	attacker.reset(slam)
	attacker.speed_scale = 2.0
	attacker.update(0.1, Vector2(30, 0), 25.0)
	attacker.update(0.4, Vector2(30, 0), 25.0)
	assert_eq(slams.size(), 1, "0.8초 예고가 0.4초로")


func test_patch_emits_at_windup_target_spot() -> void:
	var patch: EnemyAttack = EnemyAttack.new()
	patch.kind = EnemyAttack.Kind.PATCH
	patch.trigger_range = 400.0
	patch.windup_time = 1.0
	watch_signals(attacker)
	attacker.reset(patch)
	attacker.update(0.1, Vector2(120, 30), 25.0)
	assert_true(attacker.is_winding_up())
	attacker.update(1.0, Vector2(500, 0), 25.0)
	assert_signal_emitted_with_parameters(attacker, "patched", [Vector2(120, 30), patch])
	assert_eq(attacker._state, EnemyAttacker.State.RECOVER)
