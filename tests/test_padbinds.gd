extends GutTest

func after_each() -> void:
	Padbinds.apply({})


func test_defaults_match_the_project_pad_layout() -> void:
	assert_eq(Padbinds.default_code(&"attack"), Padbinds.TRIGGER_BASE + JOY_AXIS_TRIGGER_RIGHT)
	assert_eq(Padbinds.default_code(&"dodge"), JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(Padbinds.default_code(&"skill_1"), JOY_BUTTON_X)


func test_clean_keeps_valid_unique_inputs_only() -> void:
	var out: Dictionary = Padbinds.clean({"attack": 3.0, "skill_1": 3, "skill_2": 6, "skill_3": 4, "skill_4": "x", "pause": 2, "dodge": 104})
	assert_eq(out, {"attack": 3, "dodge": 104}, "중복·Start(6)·Back(4)·문자열·고정 동작은 버린다")
	assert_eq(Padbinds.clean(5), {})


func test_assign_swaps_with_the_action_using_that_input() -> void:
	var b: Dictionary = Padbinds.assign({}, &"skill_1", JOY_BUTTON_A)
	assert_eq(Padbinds.code_of(b, &"skill_1"), JOY_BUTTON_A)
	assert_eq(Padbinds.code_of(b, &"skill_4"), JOY_BUTTON_X, "skill_4가 쓰던 A를 skill_1이 가져가고 skill_4는 X를 받는다")
	assert_eq(Padbinds.assign(b, &"skill_1", JOY_BUTTON_X), {}, "원래대로 되돌리면 저장 값이 비어 있다")
	assert_eq(Padbinds.assign({}, &"skill_1", 6), {}, "Start는 쓸 수 없다")


func test_apply_replaces_pad_events_and_keeps_keyboard_ones() -> void:
	var keys_before: int = 0
	for e in InputMap.action_get_events(&"skill_1"):
		if e is InputEventKey:
			keys_before += 1
	Padbinds.apply({"skill_1": JOY_BUTTON_DPAD_UP})
	var pad_events: int = 0
	var keys: int = 0
	for e in InputMap.action_get_events(&"skill_1"):
		if e is InputEventJoypadButton:
			pad_events += 1
			assert_eq((e as InputEventJoypadButton).button_index, JOY_BUTTON_DPAD_UP)
		if e is InputEventKey:
			keys += 1
	assert_eq(pad_events, 1)
	assert_eq(keys, keys_before)
	Padbinds.apply({"attack": JOY_BUTTON_A})
	for e in InputMap.action_get_events(&"attack"):
		assert_false(e is InputEventJoypadMotion, "트리거 입력은 빠진다")
	Padbinds.apply({})
	var restored: InputEventJoypadMotion = InputEventJoypadMotion.new()
	restored.axis = JOY_AXIS_TRIGGER_RIGHT
	restored.axis_value = 1.0
	assert_true(InputMap.event_is_action(restored, &"attack"), "기본으로 복구")


func test_code_from_event_reads_buttons_and_pulled_triggers() -> void:
	var b: InputEventJoypadButton = InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_Y
	b.pressed = true
	assert_eq(Padbinds.code_from_event(b), JOY_BUTTON_Y)
	var t: InputEventJoypadMotion = InputEventJoypadMotion.new()
	t.axis = JOY_AXIS_TRIGGER_LEFT
	t.axis_value = 0.9
	assert_eq(Padbinds.code_from_event(t), Padbinds.TRIGGER_BASE + JOY_AXIS_TRIGGER_LEFT)
	t.axis_value = 0.3
	assert_eq(Padbinds.code_from_event(t), -1, "살짝 당긴 것은 무시")
	t.axis = JOY_AXIS_LEFT_X
	t.axis_value = 1.0
	assert_eq(Padbinds.code_from_event(t), -1, "스틱은 무시")


func test_save_migrate_cleans_padbinds() -> void:
	assert_eq(SaveData.migrate({"settings": {"padbinds": {"dodge": 104, "skill_2": 99}}})["settings"]["padbinds"], {"dodge": 104})
	assert_eq(SaveData.migrate({})["settings"]["padbinds"], {})


func test_keyboard_move_preset_auto_aims_when_mouse_is_still() -> void:
	var aim: PadAim = PadAim.new()
	add_child_autofree(aim)
	var enemy: Enemy = load("res://scenes/enemies/enemy.tscn").instantiate()
	enemy.data = load("res://data/enemies/charger.tres")
	add_child_autofree(enemy)
	enemy.global_position = Vector2(100, 0)
	var mouse: Vector2 = Vector2(0, 200)
	assert_eq(aim.point(Vector2.ZERO, mouse, 0.0), mouse, "마우스 방식: 마우스 조준")
	SaveManager.set_setting("keybinds", Keybinds.preset(Keybinds.PRESET_KEYBOARD))
	var target: Vector2 = aim.point(Vector2.ZERO, mouse, 0.0)
	SaveManager.set_setting("keybinds", {})
	assert_eq(target, Vector2(100, 0), "키보드 이동 방식 + 마우스 정지: 가까운 적")


func test_next_wave_resets_cooldowns() -> void:
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(p)
	p._cooldowns.resize(2)
	p._cooldowns.fill(5.0)
	p._dodge_cooldown_left = 3.0
	Events.wave_started.emit(1, 5, null)
	assert_eq(p._cooldowns, [0.0, 0.0] as Array[float])
	assert_eq(p._dodge_cooldown_left, 0.0)


func test_clear_cooldowns_wipes_slot_visuals() -> void:
	var bar: SkillSlotBar = load("res://scenes/ui/skill_slot_bar.tscn").instantiate() if ResourceLoader.exists("res://scenes/ui/skill_slot_bar.tscn") else SkillSlotBar.new()
	add_child_autofree(bar)
	bar.build([] as Array[SkillData])
	bar.start_cooldown(0, 5.0)
	await get_tree().process_frame
	bar.clear_cooldowns()
	assert_eq(bar._time_labels[0].text, "")
	assert_eq(bar._shades[0].size.y, 0.0)
