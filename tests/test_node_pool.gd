extends GutTest
# NodePool 공통 부분: 돌아온 노드를 같은 인스턴스로 다시 쓰고, 다시 꺼낼 때 처음 상태로 되돌린다.

const DAGGER: PackedScene = preload("res://scenes/projectiles/dagger.tscn")
const CHARGER: EnemyData = preload("res://data/enemies/charger.tres")


func test_projectile_reused() -> void:
	var pool: ProjectilePool = ProjectilePool.new()
	add_child_autofree(pool)
	var first: Projectile = pool.acquire(DAGGER)
	first.released.emit(first)
	await wait_physics_frames(2)
	assert_eq(pool.get_child_count(), 0, "돌아오면 트리에서 빠짐")
	assert_same(pool.acquire(DAGGER), first, "같은 인스턴스 재사용")


func test_enemy_reused_and_reset() -> void:
	var pool: EnemyPool = EnemyPool.new()
	add_child_autofree(pool)
	var target: Node2D = Node2D.new()
	add_child_autofree(target)
	var first: Enemy = pool.acquire(CHARGER, Vector2(100, 0), target)
	var id: int = first.spawn_id
	first.take_damage(1, Vector2.ZERO)
	assert_lt(first._hp, CHARGER.max_hp)
	first.released.emit(first)
	await wait_physics_frames(2)
	assert_eq(pool.get_child_count(), 0, "돌아오면 트리에서 빠짐")
	var again: Enemy = pool.acquire(CHARGER, Vector2(50, 0), target)
	assert_same(again, first, "같은 인스턴스 재사용")
	assert_eq(again._hp, CHARGER.max_hp, "다시 꺼내면 체력 처음대로")
	assert_eq(again.spawn_id, id + 1, "reset은 한 번만")
	assert_eq(again.position, Vector2(50, 0))
