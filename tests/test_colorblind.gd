extends GutTest

func test_filter_shows_only_when_a_mode_is_chosen() -> void:
	var f: ColorblindFilter = ColorblindFilter.new()
	add_child_autofree(f)
	assert_false(f.get_child(0).visible, "끔")
	f.set_mode(2)
	assert_true(f.get_child(0).visible)
	assert_eq((f.get_child(0) as ColorRect).material.get_shader_parameter("mode"), 2)
	f.set_mode(0)
	assert_false(f.get_child(0).visible)


func test_setting_change_updates_the_filter_and_defaults_are_off() -> void:
	var path: String = SaveManager.save_path
	SaveManager.save_path = "user://test_cb_save.json"
	SaveManager.data = SaveData.defaults()
	assert_eq(SaveManager.get_setting("colorblind"), 0)
	SaveManager.set_setting("colorblind", 3)
	assert_true(SaveManager._filter.get_child(0).visible)
	SaveManager.set_setting("colorblind", 0)
	assert_false(SaveManager._filter.get_child(0).visible)
	SaveManager.save_path = path
