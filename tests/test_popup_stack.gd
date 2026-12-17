extends GutTest
# 같은 자리에 글자가 연달아 뜨면 서로 가리지 않게 위로 쌓는다.


func test_second_popup_is_pushed_up() -> void:
	var popups: ComboPopups = ComboPopups.new()
	add_child_autofree(popups)
	Events.reaction_triggered.emit("빙결", Vector2(100, 100), Color.WHITE)
	Events.reaction_triggered.emit("먼지", Vector2(100, 100), Color.WHITE)
	var ys: Array[float] = []
	for c in popups.get_children():
		ys.append((c as Label).position.y)
	assert_eq(ys.size(), 2)
	assert_lt(ys[1], ys[0] - 1.0)


func test_far_popup_is_not_moved() -> void:
	var popups: ComboPopups = ComboPopups.new()
	add_child_autofree(popups)
	Events.reaction_triggered.emit("빙결", Vector2(100, 100), Color.WHITE)
	Events.reaction_triggered.emit("먼지", Vector2(400, 100), Color.WHITE)
	var kids: Array[Node] = popups.get_children()
	assert_eq((kids[0] as Label).position.y, (kids[1] as Label).position.y)
