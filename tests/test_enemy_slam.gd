extends GutTest
# 기둥에 박기(EnemySlam)와 불 지형 상태(EnemyTerrain).

const FIRE: TerrainData = preload("res://data/terrain/fire.tres")
const DATA: HazardData = preload("res://data/hazards/default.tres")


func _enemy(path: String = "res://data/enemies/charger.tres") -> Enemy:
	var enemy: Enemy = (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate()
	enemy.data = load(path)
	enemy.power = 100.0
	add_child_autofree(enemy)
	return enemy


func _pillar(cracked: bool) -> Pillar:
	var pillar: Pillar = (load("res://scenes/arena/pillar.tscn") as PackedScene).instantiate()
	pillar.position = Vector2(30, 0)
	add_child_autofree(pillar)
	pillar.setup(12.0, cracked)
	return pillar


func test_grazing_is_not_a_slam() -> void:
	assert_almost_eq(EnemySlam.impact_speed(Vector2(200, 0), Vector2.LEFT), 200.0, 0.01)
	assert_almost_eq(EnemySlam.impact_speed(Vector2(200, 0), Vector2.UP), 0.0, 0.01, "스침")
	assert_eq(EnemySlam.impact_speed(Vector2(200, 0), Vector2.RIGHT), 0.0, "멀어짐")


func test_pushed_into_pillar_hurts_stuns_and_shatters() -> void:
	var pillar: Pillar = _pillar(true)
	var enemy: Enemy = _enemy()
	enemy.take_damage(1, Vector2(400, 0))
	await wait_physics_frames(10)
	assert_eq(enemy._hp, enemy.max_hp - 1 - roundi(enemy.max_hp * DATA.slam_hp_ratio), "한 번만 박는다")
	assert_gt(enemy._hitstun_left, 0.3)
	enemy.take_damage(1, Vector2.ZERO)
	assert_gt(enemy._hitstun_left, 0.3, "기절 중에 맞아도 기절이 줄지 않는다")
	assert_true(pillar.broken)
	assert_true(pillar.shape_node.disabled)


func test_weak_push_and_solid_pillar() -> void:
	var pillar: Pillar = _pillar(false)
	var enemy: Enemy = _enemy()
	enemy.position.x = 10.0
	enemy.take_damage(1, Vector2(60, 0))
	await wait_physics_frames(10)
	assert_eq(enemy._hp, enemy.max_hp - 1, "약하면 안 다친다")
	enemy.take_damage(1, Vector2(400, 0))
	await wait_physics_frames(10)
	assert_lt(enemy._hp, enemy.max_hp - 2)
	assert_false(pillar.broken, "금이 없으면 안 부서진다")


func test_boss_only_breaks_the_pillar() -> void:
	var pillar: Pillar = _pillar(true)
	var enemy: Enemy = _enemy()
	enemy.data = enemy.data.duplicate()
	enemy.data.is_boss = true
	enemy.take_damage(1, Vector2(400, 0))
	await wait_physics_frames(10)
	assert_eq(enemy._hp, enemy.max_hp - 1)
	assert_true(pillar.broken)


func test_dash_into_pillar_stuns_longer() -> void:
	_pillar(false)
	var enemy: Enemy = _enemy()
	enemy.attacker._dir = Vector2.RIGHT
	enemy.attacker._state = EnemyAttacker.State.ACTIVE
	enemy.attacker._dash_left = 200.0
	var target: Node2D = add_child_autofree(Node2D.new())
	target.position = Vector2(300, 0)
	enemy.target = target
	await wait_physics_frames(10)
	assert_false(enemy.attacker.is_dashing())
	assert_gt(enemy._hitstun_left, DATA.slam_stun)


func test_fire_ground_burns_once_per_interval() -> void:
	var enemy: Enemy = _enemy()
	enemy.set_physics_process(false)
	enemy.terrain = TerrainField.new([Vector2.ZERO] as Array[Vector2], [FIRE] as Array[TerrainData], 40.0)
	enemy._terrain_fx.update_status(0.1)
	assert_true(enemy.has_status(StatusEffect.Kind.BURN))
	enemy.remove_status(&"burn")
	enemy._terrain_fx.update_status(FIRE.status_interval - 0.5)
	assert_false(enemy.has_status(StatusEffect.Kind.BURN), "반응으로 지운 뒤 바로 다시 걸리지 않는다")
	enemy._terrain_fx.update_status(0.6)
	assert_true(enemy.has_status(StatusEffect.Kind.BURN))


func test_boss_and_fire_enemy_do_not_catch_fire() -> void:
	var enemy: Enemy = _enemy("res://data/enemies/fire_charger.tres")
	enemy.set_physics_process(false)
	enemy.terrain = TerrainField.new([Vector2.ZERO] as Array[Vector2], [FIRE] as Array[TerrainData], 40.0)
	enemy._terrain_fx.update_status(0.1)
	assert_false(enemy.has_status(StatusEffect.Kind.BURN), "불 적")
	enemy.data = (load("res://data/enemies/charger.tres") as EnemyData).duplicate()
	enemy.data.is_boss = true
	enemy._terrain_fx.update_status(0.1)
	assert_false(enemy.has_status(StatusEffect.Kind.BURN), "보스")


func test_cannot_be_stun_locked_against_pillar() -> void:
	_pillar(false)
	var enemy: Enemy = _enemy()
	enemy.position.x = 10.0
	# 1.5초 동안 평타 넉백(150)으로 계속 기둥에 민다.
	for i in 6:
		enemy.take_damage(1, Vector2(150, 0))
		await wait_physics_frames(15)
	assert_eq(enemy._hp, enemy.max_hp - 6 - roundi(enemy.max_hp * DATA.slam_hp_ratio), "박기는 한 번만")
	assert_lt(enemy._hitstun_left, DATA.slam_stun / 2.0, "기절이 풀린다")


func test_ground_burn_marks_without_damage() -> void:
	var status: StatusTracker = StatusTracker.new()
	status.apply(FIRE.enemy_status as StatusEffect, 0)
	assert_true(status.has(StatusEffect.Kind.BURN))
	assert_eq(status.update(1.5), 0)
