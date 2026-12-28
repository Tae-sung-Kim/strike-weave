extends GutTest

var _saved_path: String


func before_each() -> void:
	_saved_path = SaveManager.save_path
	SaveManager.save_path = "user://test_tutorial_save.json"
	SaveManager.data = SaveData.defaults()
	RunManager.selected_mode = 0


func after_each() -> void:
	SaveManager.save_path = _saved_path
	DirAccess.remove_absolute("user://test_tutorial_save.json")


func _press(action: StringName) -> InputEventAction:
	var e: InputEventAction = InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func test_steps_advance_only_on_the_awaited_action() -> void:
	assert_eq(TutorialSteps.advance(0, TutorialSteps.ATTACK), 0, "이동을 기다리는데 평타는 무시")
	assert_eq(TutorialSteps.advance(0, TutorialSteps.MOVE), 1)
	assert_false(TutorialSteps.is_done(4))
	assert_true(TutorialSteps.is_done(TutorialSteps.advance(4, TutorialSteps.DODGE)))
	assert_eq(TutorialSteps.advance(9, TutorialSteps.MOVE), 9, "끝난 뒤는 그대로")


func test_hint_walks_through_steps_then_marks_done() -> void:
	var hint: TutorialHint = load("res://scenes/ui/tutorial_hint.tscn").instantiate()
	add_child_autofree(hint)
	assert_false(hint.is_queued_for_deletion())
	hint._input(_press(&"attack"))
	assert_eq(hint._step, 0, "순서가 아니면 안 넘어간다")
	for action in [&"move_to", &"attack", &"skill_3", &"dodge"]:
		hint._input(_press(action))
	assert_true(SaveManager.get_setting("tutorial_done"))
	assert_true(hint.is_queued_for_deletion())


func test_skip_and_already_done_remove_the_hint() -> void:
	SaveManager.data["settings"]["tutorial_done"] = true
	var done: TutorialHint = load("res://scenes/ui/tutorial_hint.tscn").instantiate()
	add_child_autofree(done)
	assert_true(done.is_queued_for_deletion(), "이미 마쳤으면 안 나온다")
	SaveManager.data["settings"]["tutorial_done"] = false
	var hint: TutorialHint = load("res://scenes/ui/tutorial_hint.tscn").instantiate()
	add_child_autofree(hint)
	hint._finish()
	assert_true(SaveManager.get_setting("tutorial_done"))


func test_no_skills_step_tells_how_to_equip() -> void:
	var hint: TutorialHint = load("res://scenes/ui/tutorial_hint.tscn").instantiate()
	add_child_autofree(hint)
	hint._step = 2
	hint._show_step()
	assert_eq(hint._label.text, tr("TUT_NO_SKILL"))


func test_settings_replay_button_turns_tutorial_back_on() -> void:
	var menu: SettingsMenu = load("res://scenes/ui/settings_menu.tscn").instantiate()
	add_child_autofree(menu)
	SaveManager.set_setting("tutorial_done", true)
	menu.open()
	assert_false(menu._tutorial_button.button_pressed, "끝낸 상태 = 꺼짐")
	menu._tutorial_button.button_pressed = true
	assert_false(SaveManager.get_setting("tutorial_done"))
	menu._tutorial_button.button_pressed = false
	assert_true(SaveManager.get_setting("tutorial_done"), "다시 끄면 안내를 안 본다")


func test_combo_step_waits_for_a_real_combo() -> void:
	var hint: TutorialHint = load("res://scenes/ui/tutorial_hint.tscn").instantiate()
	add_child_autofree(hint)
	var run: RunData = load("res://data/waves/run_default.tres")
	hint._on_slots(RunLoadout.start_slots(run, run.weapons[0], 5))
	assert_eq(hint.combo_pair(), [&"skill_1", &"skill_2"] as Array[StringName], "새 세이브: 베기 → 찌르기")
	for action in [&"move_to", &"attack", &"skill_1", &"dodge"]:
		hint._input(_press(action))
	assert_eq(TutorialSteps.ORDER[hint._step], TutorialSteps.COMBO, "콤보 전에는 안 넘어감")
	Events.combo_landed.emit(0.7, Vector2.ZERO)
	assert_eq(TutorialSteps.ORDER[hint._step], TutorialSteps.COMBO, "감소 콤보는 아님")
	Events.combo_landed.emit(1.5, Vector2.ZERO)
	assert_eq(TutorialSteps.ORDER[hint._step], TutorialSteps.DODGE)
