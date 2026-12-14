extends GutTest
# 외형 창: 부위마다 선택지가 있고, 고르면 저장되며 같은 부위 안에서 하나만 눌려 있다.


func _screen() -> LookScreen:
	var screen: LookScreen = (load("res://scenes/ui/look_screen.tscn") as PackedScene).instantiate() as LookScreen
	add_child_autofree(screen)
	return screen


var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	SaveManager.data = SaveData.defaults()
	SaveManager.save_path = "user://test_look_screen.json"


func after_each() -> void:
	DirAccess.remove_absolute("user://test_look_screen.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func test_has_choices_for_each_slot() -> void:
	var s: LookScreen = _screen()
	assert_eq([s._choices[0].size(), s._choices[1].size(), s._choices[2].size()], [2, 3, 5])


func test_choosing_saves_and_marks_only_one_per_slot() -> void:
	var s: LookScreen = _screen()
	s.open()
	var hair: Array = s._choices[1]
	(hair[2] as Button).button_pressed = true
	(hair[2] as Button).pressed.emit()
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.HAIR), "long_hair")
	assert_true((hair[2] as Button).button_pressed)
	assert_false((hair[0] as Button).button_pressed)
	s.close()


func test_open_marks_saved_choice() -> void:
	SaveManager.data["selected_look"]["gender"] = "female"
	var s: LookScreen = _screen()
	s.open()
	assert_true((s._choices[0][1] as Button).button_pressed)
	assert_false((s._choices[0][0] as Button).button_pressed)


func test_preview_cycles_levels_and_applies_to_stage() -> void:
	var s: LookScreen = _screen()
	s.open()
	s._shift_preview(1)
	s._shift_preview(1)
	assert_eq(s.stage.preview_level, LevelTiers.STEPS[s._preview_step - 1])
	var before: int = s._preview_step
	s._shift_preview(-1)
	assert_eq(s._preview_step, before - 1)
	for i in LevelTiers.STEPS.size() + 1:
		s._shift_preview(1)
	assert_eq(s._preview_step, before - 1, "한 바퀴 돌면 제자리")
