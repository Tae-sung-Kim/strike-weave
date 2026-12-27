extends GutTest
# 오른쪽 스틱(aim_down)을 밀면 글 창이 아래로 스크롤된다.


func test_stick_down_scrolls() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size = Vector2(100, 50)
	var tall: Control = Control.new()
	tall.custom_minimum_size = Vector2(80, 500)
	scroll.add_child(tall)
	add_child_autofree(scroll)
	await get_tree().process_frame
	Input.action_press("aim_down")
	PadScroll.step(scroll, 0.1)
	Input.action_release("aim_down")
	assert_gt(scroll.scroll_vertical, 0)
	PadScroll.step(scroll, 0.1)
	assert_eq(scroll.scroll_vertical, roundi(PadScroll.SPEED * 0.1), "놓으면 멈춤")


func test_attached_scroll_moves_unless_focus_is_inside() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size = Vector2(100, 50)
	PadScroll.attach(scroll)
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(80, 500)
	var button: Button = Button.new()
	box.add_child(button)
	scroll.add_child(box)
	add_child_autofree(scroll)
	await get_tree().process_frame
	Input.action_press("aim_down")
	# 프레임 수가 아니라 시간으로 기다린다(헤드리스는 프레임이 아주 짧을 수 있다).
	await wait_seconds(0.1)
	var moved: int = scroll.scroll_vertical
	assert_gt(moved, 0, "붙인 칸은 스틱으로 내려간다")
	button.grab_focus()
	scroll.scroll_vertical = 0
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("aim_down")
	assert_eq(scroll.scroll_vertical, 0, "포커스가 칸 안에 있으면 포커스 이동에 맡긴다")


func test_tiny_frames_still_scroll() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size = Vector2(100, 50)
	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(80, 500)
	scroll.add_child(box)
	add_child_autofree(scroll)
	await get_tree().process_frame
	Input.action_press("aim_down")
	var carry: float = 0.0
	for i in 10:
		carry = PadScroll.step(scroll, 0.001, carry)
	Input.action_release("aim_down")
	assert_gt(scroll.scroll_vertical, 0, "한 프레임 몫이 1픽셀보다 작아도 모아서 움직인다")
