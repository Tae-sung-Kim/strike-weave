extends GutTest


func test_direction_per_kind() -> void:
	assert_eq(DodgeRule.direction(WeaponData.DodgeKind.ROLL, 0.0), Vector2.RIGHT)
	assert_almost_eq(DodgeRule.direction(WeaponData.DodgeKind.BACKSTEP, 0.0).x, -1.0, 0.0001, "뒷걸음은 반대 방향")
	assert_eq(DodgeRule.direction(WeaponData.DodgeKind.BLINK, 0.0), Vector2.RIGHT)


func test_blink_look_and_defaults() -> void:
	assert_eq(DodgeRule.squash(WeaponData.DodgeKind.BLINK, Vector2(1.3, 0.7)), Vector2.ONE)
	assert_eq(DodgeRule.squash(WeaponData.DodgeKind.ROLL, Vector2(1.3, 0.7)), Vector2(1.3, 0.7))
	assert_almost_eq(DodgeRule.alpha(WeaponData.DodgeKind.BLINK, 0.5), DodgeRule.BLINK_ALPHA, 0.0001)
	assert_almost_eq(DodgeRule.alpha(WeaponData.DodgeKind.BACKSTEP, 0.5), 0.5, 0.0001)


func test_weapon_dodge_values() -> void:
	var sword: WeaponData = load("res://data/weapons/default.tres")
	assert_eq(sword.dodge_kind, WeaponData.DodgeKind.ROLL, "검은 구르기")
	assert_almost_eq(sword.dodge_cooldown, 1.6, 0.0001)
	assert_eq((load("res://data/weapons/bow.tres") as WeaponData).dodge_kind, WeaponData.DodgeKind.BACKSTEP)
	var staff: WeaponData = load("res://data/weapons/staff.tres")
	assert_eq(staff.dodge_kind, WeaponData.DodgeKind.BLINK)
	assert_true(staff.dodge_speed * staff.dodge_time > 60.0, "순간이동은 구르기보다 멀리")


## 회피하지 않았으면 맞았을 공격이면, 순간이동으로 이미 멀리 갔어도 완벽 회피다. 적 투사체도 센다.
func test_perfect_dodge_counts_the_same_for_every_weapon() -> void:
	var path: String = SaveManager.save_path
	SaveManager.save_path = "user://zz_test_dodge.dat"
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	arena.obstacles = null
	add_child_autofree(arena)
	await wait_physics_frames(2)
	arena.set_physics_process(false)
	arena.pool.terrain = null
	var player: Player = arena.player
	player.set_physics_process(false)
	var spot: Vector2 = player.global_position
	var enemy: Enemy = arena.pool.acquire(load("res://data/enemies/tank.tres"), spot + Vector2(200, 0), player)
	enemy.set_physics_process(false)
	var shot: EnemyAttack = load("res://data/enemies/shooter_shot.tres")
	watch_signals(Events)
	var expected: int = 0
	for w in RunManager.RUN.weapons:
		# 내려찍기: 몸은 이미 범위 밖, 시작한 자리는 범위 안.
		player.global_position = spot
		player.health._invuln_left = 0.0
		player.health.grant_invuln(w.dodge_invuln_time)
		player.health.start_dodge_window(w.dodge_invuln_time)
		player.global_position = spot + Vector2(-w.dodge_speed * w.dodge_time, 0)
		enemy.global_position = spot + Vector2(40, 0)
		enemy._on_slammed(45.0, 5)
		enemy._on_slammed(45.0, 5)
		expected += 1
		assert_signal_emit_count(Events, "perfect_dodge", expected, "%s 내려찍기 한 번" % w.id)
		# 투사체가 시작한 자리를 지나간다.
		player.global_position = spot
		player.health.start_dodge_window(w.dodge_invuln_time)
		player.global_position = spot + Vector2(0, -80)
		var bolt: Projectile = enemy.projectiles.acquire(shot.projectile_scene)
		bolt.launch(spot + Vector2(12, 0), Vector2.LEFT, shot.projectile_speed, 5, 3.0, enemy)
		await wait_physics_frames(4)
		expected += 1
		assert_signal_emit_count(Events, "perfect_dodge", expected, "%s 투사체" % w.id)
		assert_false(bolt.is_flying(), "%s 완벽 회피한 투사체는 사라진다" % w.id)
	# 어느 자리에도 안 닿는 공격과 창이 끝난 뒤는 안 센다.
	player.health.start_dodge_window(0.2)
	player.health.check_near_slam(spot + Vector2(300, 0), 45.0)
	player.health._dodge_window = 0.0
	player.health.check_near_slam(player.global_position, 45.0)
	assert_signal_emit_count(Events, "perfect_dodge", expected)
	SaveManager.save_path = path
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("zz_test_dodge"):
			DirAccess.remove_absolute("user://" + f)
