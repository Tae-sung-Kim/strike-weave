extends GutTest
# 마우스 모양: 그림이 제대로 그려지는지, 크기(웹은 128px까지), 전투가 아닐 때는 화살표.


func test_images_are_drawn_and_fit_the_browser_limit() -> void:
	for shapes: String in [MouseCursor.AIM, MouseCursor.ARROW]:
		assert_eq(MouseCursor.draw(shapes, 2.0).get_size(), Vector2i(56, 56))
		assert_lte(MouseCursor.draw(shapes, 99.0).get_width(), 128)
	var aim: Image = MouseCursor.draw(MouseCursor.AIM, 2.0)
	assert_gt(aim.get_pixel(28, 28).a, 0.9, "가운데 보석")
	for at: Vector2i in [Vector2i(14, 14), Vector2i(42, 14), Vector2i(14, 42), Vector2i(42, 42)]:
		assert_gt(aim.get_pixelv(at).a, 0.9, "네 모서리 창날")
	assert_eq(aim.get_pixel(28, 4).a, 0.0, "빈칸은 투명")
	var arrow: Image = MouseCursor.draw(MouseCursor.ARROW, 2.0)
	assert_gt(arrow.get_pixelv(Vector2(arrow.get_size()) * MouseCursor.ARROW_TIP + Vector2.ONE).a, 0.5, "누르는 점이 화살촉 끝")


func test_aim_only_in_an_unpaused_arena() -> void:
	var tree: SceneTree = get_tree()
	var old: Node = tree.current_scene
	assert_false(MouseCursor.is_fighting(tree), "아레나가 아니면 화살표")
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	tree.root.add_child(arena)
	tree.current_scene = arena
	assert_true(MouseCursor.is_fighting(tree))
	tree.paused = true
	assert_false(MouseCursor.is_fighting(tree), "창이 열리면 화살표")
	tree.paused = false
	tree.current_scene = old
	arena.free()
