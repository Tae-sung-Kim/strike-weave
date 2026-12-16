extends GutTest
# 번개 지형: 플레이어가 주기마다 경직하고, 경직 중에는 몸 전체(Visual)가 노랗게 보인다.


func test_player_is_shocked_and_tinted_on_lightning_terrain() -> void:
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(p)
	await get_tree().physics_frame
	var zone: TerrainData = load("res://data/terrain/lightning.tres")
	p.health.terrain = TerrainField.new([Vector2.ZERO] as Array[Vector2], [zone] as Array[TerrainData], 200.0)
	p.global_position = Vector2.ZERO
	var shocked: bool = false
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < zone.shock_interval * 1000.0 + 1500.0:
		await get_tree().physics_frame
		if p._shock.left > 0.0:
			shocked = true
			assert_lt(p.visual.modulate.b, 0.5, "노란색(파랑이 빠짐)")
			break
	assert_true(shocked, "주기 안에 감전한다")
	p.health.terrain = null
	p._shock.left = 0.0
	await get_tree().physics_frame
	assert_eq(p.visual.modulate, Color.WHITE, "끝나면 원래 색")


func test_bolt_points_start_inside_and_end_outside() -> void:
	var pts: PackedVector2Array = ShockFx.bolt_points(0.0, 6.0, 18.0, 4, 3.0)
	assert_eq(pts.size(), 5)
	assert_eq(pts[0], Vector2(6.0, 0.0))
	assert_almost_eq(pts[4].length(), 18.0, 0.001)


func test_bolts_show_only_while_shocked() -> void:
	var fx: ShockFx = ShockFx.new()
	add_child_autofree(fx)
	fx.tick(true, 0.016)
	assert_true(fx.get_child(0).visible)
	assert_gt(fx.get_child(0).points.size(), 1)
	fx.tick(false, 0.016)
	assert_false(fx.get_child(0).visible)
