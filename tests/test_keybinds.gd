extends GutTest

func after_each() -> void:
	Keybinds.apply({})


func test_clean_keeps_only_valid_unique_actions() -> void:
	var out: Dictionary = Keybinds.clean({"attack": 70.0, "skill_1": 70, "skill_2": -3, "pause": 80, "skill_3": "x", "dodge": 81})
	assert_eq(out, {"attack": 70, "dodge": 81}, "같은 키 둘째, 음수, 문자열, 바꿀 수 없는 액션은 버린다")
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


func test_action_without_a_key_cannot_take_another_actions_key() -> void:
	assert_eq(Keybinds.default_code(&"dodge"), 0, "회피 기본은 마우스 우클릭(키 없음)")
	var w: int = Keybinds.default_code(&"skill_2")
	assert_eq(Keybinds.assign({}, &"dodge", w), {}, "맞바꿀 키가 없어 거절")
	assert_eq(Keybinds.assign({}, &"dodge", 99999), {"dodge": 99999}, "안 쓰는 키는 추가로 받는다")
