extends GutTest


func test_squash_along_hit_direction() -> void:
	var h: Vector2 = HitReaction.squash_scale(Vector2.RIGHT, 0.3)
	assert_almost_eq(h.x, 0.7, 0.0001, "가로로 맞으면 가로가 줄어든다")
	assert_almost_eq(h.y, 1.3, 0.0001)
	var v: Vector2 = HitReaction.squash_scale(Vector2.UP, 0.3)
	assert_almost_eq(v.x, 1.3, 0.0001)
	assert_almost_eq(v.y, 0.7, 0.0001)
	assert_eq(HitReaction.squash_scale(Vector2.ZERO, 0.3), Vector2.ONE)


func test_hitstun_scaled_by_resist() -> void:
	assert_almost_eq(HitReaction.hitstun(0.2, 0.0), 0.2, 0.0001)
	assert_almost_eq(HitReaction.hitstun(0.2, 0.5), 0.1, 0.0001)
	assert_almost_eq(HitReaction.hitstun(0.2, 1.0), 0.0, 0.0001, "보스급은 경직 없음")
