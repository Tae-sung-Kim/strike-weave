extends GutTest
# 마우스 모양: 그림 크기(웹은 128px까지)와 테두리, 전투가 아닐 때는 화살표.


func test_images_fit_the_browser_limit_and_have_an_outline() -> void:
	for rows: Array[String] in [MouseCursor.AIM, MouseCursor.ARROW]:
		for row in rows:
			assert_eq(row.length(), rows[0].length(), "격자 줄 길이가 같다")
		var big: Image = MouseCursor.draw(rows, MouseCursor.MAX_SCALE)
		assert_lte(maxi(big.get_width(), big.get_height()), 128)
	var arrow: Image = MouseCursor.draw(MouseCursor.ARROW, 1)
	assert_almost_eq(arrow.get_pixel(1, 1).r, MouseCursor.COLOR.r, 0.01, "끝 칸")
	assert_almost_eq(arrow.get_pixel(0, 0).r, MouseCursor.OUTLINE.r, 0.01, "테두리")
	assert_eq(arrow.get_pixel(9, 1).a, 0.0, "빈칸은 투명")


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
