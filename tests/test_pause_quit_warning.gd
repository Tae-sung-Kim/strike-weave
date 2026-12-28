extends GutTest
# 일시정지 그만두기 안내 문구(순수 계산).

const PauseMenuScript: Script = preload("res://scenes/ui/pause_menu.gd")


func test_nothing_at_risk_shows_nothing() -> void:
	assert_eq(PauseMenuScript.quit_warning(0, 0, "L %s", "G%s", "I%d"), "")


func test_gold_and_items_are_listed() -> void:
	assert_eq(PauseMenuScript.quit_warning(16, 2, "L %s", "G%s", "I%d"), "L G+16 · I2")
	assert_eq(PauseMenuScript.quit_warning(0, 1, "L %s", "G%s", "I%d"), "L I1")


## 일시정지 메뉴에 의뢰 줄이 뜨고, 확인을 거쳐 취소하면 사라진다.
func test_quest_can_be_canceled_after_confirm() -> void:
	var path: String = SaveManager.save_path
	var data: Dictionary = SaveManager.data
	SaveManager.save_path = "user://zz_test_pause_quest.dat"
	SaveManager.data = SaveData.defaults()
	SaveManager.data["quests"] = {"offers": [{"id": "dodge", "reward": "currency:100"}], "choice": "dodge", "count": 3}
	RunManager.quests.begin(preload("res://data/modes/stage.tres"), RunManager.RUN)
	var menu: CanvasLayer = add_child_autofree(load("res://scenes/ui/pause_menu.tscn").instantiate())
	menu._on_pause_changed(true)
	assert_true(menu._quest_row.visible)
	menu._quest_cancel.pressed.emit()
	assert_true(menu._confirm.visible)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_eq(menu._confirm._cancel.find_valid_focus_neighbor(side), menu._confirm._ok, "뒤 메뉴로 포커스가 안 샌다")
	assert_not_null(RunManager.quests.quest, "묻기만 하고 아직 취소 안 함")
	menu._confirm._ok.pressed.emit()
	assert_null(RunManager.quests.quest)
	assert_false(menu._quest_row.visible)
	assert_eq(SaveManager.data["quests"]["choice"], "")
	menu._on_pause_changed(false)
	RunManager.quests.finish()
	SaveManager.data = data
	SaveManager.save_path = path
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("zz_test_pause_quest"):
			DirAccess.remove_absolute("user://" + f)
