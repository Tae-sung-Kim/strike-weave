extends GutTest
# EffectPool: 끝나면 돌아오고, 다시 꺼내면 같은 인스턴스를 처음 상태로 쓴다.

const SPARK: PackedScene = preload("res://scenes/effects/hit_spark.tscn")

var pool: EffectPool


func before_each() -> void:
	pool = EffectPool.new()
	add_child_autofree(pool)


func test_returns_and_reuses() -> void:
	pool.play(SPARK, Vector2(10, 20), Vector2.LEFT, Color.RED, 2.0)
	assert_eq(pool.get_child_count(), 1)
	var first: BurstEffect = pool.get_child(0)
	assert_eq(first.global_position, Vector2(10, 20))
	assert_true(first.emitting)
	await wait_for_signal(first.finished, first.lifetime + 1.0)
	await wait_physics_frames(2)
	assert_eq(pool.get_child_count(), 0, "끝나면 트리에서 빠짐")
	assert_eq(first.scale, Vector2.ONE, "되돌림")
	pool.play(SPARK, Vector2(5, 5), Vector2.ZERO, Color.WHITE)
	assert_same(pool.get_child(0), first, "같은 인스턴스 재사용")
	assert_eq(first.color, Color.WHITE)


func test_count() -> void:
	pool.play(SPARK, Vector2.ZERO, Vector2.RIGHT, Color.WHITE, 1.0, 2)
	assert_eq(pool.get_child_count(), 2)
