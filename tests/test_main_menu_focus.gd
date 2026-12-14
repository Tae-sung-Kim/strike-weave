extends GutTest
# 메인 메뉴 방향키: 줄 순서대로 위아래, 모드 줄에서 좌우 키는 값을 바꾼다.


func _menu() -> MainMenu:
	var menu: MainMenu = (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child_autofree(menu)
	return menu


func after_each() -> void:
	RunManager.selected_mode = 0


func _key(action: String) -> InputEventAction:
	var e: InputEventAction = InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func test_down_moves_start_to_mode_row_then_tier_row() -> void:
	var menu: MainMenu = _menu()
	var mode_row: Button = menu._mode_focus
	assert_eq(menu.start_button.get_node(menu.start_button.focus_neighbor_bottom), mode_row)
	assert_eq(mode_row.get_node(mode_row.focus_neighbor_bottom), menu._tier_focus)
	assert_eq(menu._tier_focus.get_node(menu._tier_focus.focus_neighbor_bottom), menu._look_focus[0])
	assert_eq(menu._look_focus[0].get_node(menu._look_focus[0].focus_neighbor_bottom), menu.weapon_button)


func test_left_right_on_mode_row_changes_mode() -> void:
	var menu: MainMenu = _menu()
	menu._mode_focus.gui_input.emit(_key("ui_right"))
	assert_eq(RunManager.selected_mode, 1)
	menu._mode_focus.gui_input.emit(_key("ui_left"))
	assert_eq(RunManager.selected_mode, 0)


func test_focus_wraps_around_top_and_bottom() -> void:
	var menu: MainMenu = _menu()
	assert_eq(menu.start_button.get_node(menu.start_button.focus_neighbor_top), menu.settings_button, "시작 위 = 맨 아래 줄")
	assert_eq(menu.quit_button.get_node(menu.quit_button.focus_neighbor_bottom), menu.start_button, "종료 아래 = 시작")
	assert_eq(menu.quit_button.get_node(menu.quit_button.focus_neighbor_right), menu.settings_button, "줄 끝 오른쪽 = 줄 처음")


func test_look_row_has_three_cells_left_right_moves_focus_accept_cycles() -> void:
	var menu: MainMenu = _menu()
	assert_eq(menu._look_focus.size(), 3)
	var first: Button = menu._look_focus[0]
	assert_eq(first.get_node(first.focus_neighbor_right), menu._look_focus[1])
	assert_eq(first.get_node(first.focus_neighbor_left), menu._look_focus[2], "줄 끝은 이어진다")
	var before: String = SaveManager.get_selected_look_id(LookData.Slot.HAIR)
	menu._look_focus[1].pressed.emit()
	assert_ne(SaveManager.get_selected_look_id(LookData.Slot.HAIR), before)
