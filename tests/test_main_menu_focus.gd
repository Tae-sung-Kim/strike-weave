extends GutTest
# 메인 메뉴 방향키: 줄 순서대로 위아래, 모드 줄에서 좌우 키는 값을 바꾼다.


var _orig_path: String


func before_each() -> void:
	_orig_path = SaveManager.save_path
	SaveManager.save_path = "user://test_menu_focus.dat"


func _menu() -> MainMenu:
	var menu: MainMenu = (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child_autofree(menu)
	return menu


func after_each() -> void:
	RunManager.selected_mode = 0
	SaveManager.save_path = _orig_path
	DirAccess.remove_absolute("user://test_menu_focus.dat")
	DirAccess.remove_absolute("user://test_menu_focus.dat.bak")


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
	assert_eq(menu._tier_focus.get_node(menu._tier_focus.focus_neighbor_bottom), menu._stage_focus)
	assert_eq(menu._stage_focus.get_node(menu._stage_focus.focus_neighbor_bottom), menu.weapon_button)


func test_left_right_on_mode_row_changes_mode() -> void:
	var menu: MainMenu = _menu()
	menu._mode_focus.gui_input.emit(_key("ui_right"))
	assert_eq(RunManager.selected_mode, 1)
	menu._mode_focus.gui_input.emit(_key("ui_left"))
	assert_eq(RunManager.selected_mode, 0)


func test_focus_wraps_around_top_and_bottom() -> void:
	var menu: MainMenu = _menu()
	assert_eq(menu.start_button.get_node(menu.start_button.focus_neighbor_top), menu.guide_button, "시작 위 = 맨 아래 줄(첫 버튼)")
	assert_eq(menu.quit_button.get_node(menu.quit_button.focus_neighbor_bottom), menu.training_button, "종료 아래 = 맨 위 줄의 오른쪽 끝(연습장)")
	assert_eq(menu.quit_button.get_node(menu.quit_button.focus_neighbor_right), menu.guide_button, "줄 끝 오른쪽 = 줄 처음")

