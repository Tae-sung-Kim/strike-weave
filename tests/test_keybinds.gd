extends GutTest

func after_each() -> void:
	Keybinds.apply({})


func test_clean_keeps_only_valid_unique_actions() -> void:
	var out: Dictionary = Keybinds.clean({"attack": 70.0, "skill_1": 70, "skill_2": -1, "pause": 80, "skill_3": "x", "dodge": -3})
	assert_eq(out, {"attack": 70, "skill_2": -1, "dodge": -3}, "같은 키 둘째, 문자열, 바꿀 수 없는 액션은 버린다")
	assert_eq(Keybinds.clean("junk"), {})


func test_conflict_and_assign_swap_keys() -> void:
	var q: int = Keybinds.default_code(&"skill_1")
	var w: int = Keybinds.default_code(&"skill_2")
	assert_gt(q, 0)
	assert_eq(Keybinds.conflict({}, &"skill_1", w), &"skill_2")
	assert_eq(Keybinds.conflict({}, &"skill_1", 999999), &"")
	var swapped: Dictionary = Keybinds.assign({}, &"skill_1", w)
	assert_eq(Keybinds.code_of(swapped, &"skill_1"), w)
	assert_eq(Keybinds.code_of(swapped, &"skill_2"), q, "충돌한 액션은 원래 키를 받는다")


func test_assign_default_key_leaves_nothing_saved() -> void:
	var q: int = Keybinds.default_code(&"skill_1")
	var moved: Dictionary = Keybinds.assign({}, &"skill_1", 12345)
	assert_eq(Keybinds.assign(moved, &"skill_1", q), {}, "기본 키로 되돌리면 저장 값이 비어 있다")


func test_apply_changes_input_map_and_keeps_pad_events() -> void:
	var before: int = InputMap.action_get_events(&"attack").size()
	Keybinds.apply({"attack": KEY_F9})
	var keys: int = 0
	for e in InputMap.action_get_events(&"attack"):
		if e is InputEventKey:
			keys += 1
			assert_eq((e as InputEventKey).physical_keycode, KEY_F9 as Key)
	assert_eq(keys, 1)
	assert_eq(InputMap.action_get_events(&"attack").size(), before, "패드 이벤트는 그대로")
	Keybinds.apply({})
	assert_eq(Keybinds.code_of({}, &"attack"), Keybinds.default_code(&"attack"))
	assert_true(InputMap.event_is_action(_key(Keybinds.default_code(&"attack")), &"attack"), "기본 키로 복구")


func _key(code: int) -> InputEventKey:
	var k: InputEventKey = InputEventKey.new()
	k.physical_keycode = code as Key
	return k


func test_save_migrate_cleans_keybinds_and_new_settings() -> void:
	var out: Dictionary = SaveData.migrate({"settings": {"keybinds": {"attack": 70, "bad": 5}, "colorblind": 9, "tutorial_done": true}})
	assert_eq(out["settings"]["keybinds"], {"attack": 70})
	assert_eq(out["settings"]["colorblind"], 3, "0~3으로 자른다")
	assert_true(out["settings"]["tutorial_done"])
	assert_eq(SaveData.migrate({})["settings"]["keybinds"], {})


func test_mouse_buttons_are_bindable_and_left_click_is_not() -> void:
	assert_eq(Keybinds.default_code(&"dodge"), -MOUSE_BUTTON_RIGHT, "회피 기본은 우클릭")
	assert_true(Keybinds.is_valid(-MOUSE_BUTTON_MIDDLE))
	assert_true(Keybinds.is_valid(-MOUSE_BUTTON_LEFT), "좌클릭도 할당 가능")
	assert_eq(Keybinds.default_code(&"move_to"), -MOUSE_BUTTON_LEFT)
	assert_false(Keybinds.is_valid(-MOUSE_BUTTON_WHEEL_UP))
	# 회피를 키로, 스킬 1을 우클릭으로: 우클릭이 회피에서 빠진다.
	var b: Dictionary = Keybinds.assign({}, &"dodge", KEY_SPACE)
	b = Keybinds.assign(b, &"skill_1", -MOUSE_BUTTON_RIGHT)
	Keybinds.apply(b)
	assert_true(InputMap.event_is_action(_mouse(MOUSE_BUTTON_RIGHT), &"skill_1"))
	assert_false(InputMap.event_is_action(_mouse(MOUSE_BUTTON_RIGHT), &"dodge"))


func test_dodge_can_swap_with_a_key_action_and_return_to_right_click() -> void:
	var w: int = Keybinds.default_code(&"skill_2")
	var swapped: Dictionary = Keybinds.assign({}, &"dodge", w)
	assert_eq(Keybinds.code_of(swapped, &"skill_2"), -MOUSE_BUTTON_RIGHT, "회피가 쓰던 우클릭을 스킬 2가 받는다")
	assert_eq(Keybinds.assign(swapped, &"dodge", -MOUSE_BUTTON_RIGHT), {}, "우클릭으로 되돌리면 저장 값이 비어 있다")


func _mouse(index: int) -> InputEventMouseButton:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = index as MouseButton
	e.pressed = true
	return e


func test_left_click_on_attack_moves_movement_to_the_other_input() -> void:
	var b: Dictionary = Keybinds.assign({}, &"attack", -MOUSE_BUTTON_LEFT)
	assert_eq(Keybinds.code_of(b, &"attack"), -MOUSE_BUTTON_LEFT)
	assert_eq(Keybinds.code_of(b, &"move_to"), Keybinds.default_code(&"attack"), "이동이 평타가 쓰던 Space를 받는다")
	Keybinds.apply(b)
	assert_true(InputMap.event_is_action(_mouse(MOUSE_BUTTON_LEFT), &"attack"))
	assert_false(InputMap.event_is_action(_mouse(MOUSE_BUTTON_LEFT), &"move_to"))
