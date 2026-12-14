extends GutTest
# 화면에 보여 줄 입력 이름(키보드/패드)과 패드 메뉴 확인·취소 버튼.


func test_keyboard_and_pad_names() -> void:
	assert_eq(InputHint.text(&"skill_1", false), "Q")
	assert_eq(InputHint.text(&"skill_1", true), "X")
	assert_eq(InputHint.text(&"skill_4", true), "A")
	assert_eq(InputHint.text(&"dodge", true), "RB")
	assert_eq(InputHint.text(&"attack", true), "RT")
	assert_eq(InputHint.text(&"pause", true), "Start")


func test_all_skill_actions_have_distinct_pad_buttons() -> void:
	var seen: Dictionary = {}
	for action in Player.SKILL_ACTIONS:
		var name: String = InputHint.text(action, true)
		assert_ne(name, "?", "%s 패드 버튼 있음" % action)
		assert_false(seen.has(name), "%s 겹침" % name)
		seen[name] = true
	assert_false(seen.has(InputHint.text(&"dodge", true)), "회피와 스킬 버튼이 안 겹침")
	assert_false(seen.has(InputHint.text(&"attack", true)))


func test_playstation_names() -> void:
	assert_true(InputHint.is_playstation("PS5 Controller"))
	assert_true(InputHint.is_playstation("Sony DualSense"))
	assert_false(InputHint.is_playstation("Xbox 360 Controller"))
	assert_eq(InputHint.text(&"skill_1", true, "PS4 Controller"), "□")
	assert_eq(InputHint.text(&"dodge", true, "PS4 Controller"), "R1")


func test_menu_accept_and_cancel_have_pad_buttons() -> void:
	PadMenuInput.ensure()
	PadMenuInput.ensure()
	assert_eq(InputHint.text(&"ui_accept", true), "A")
	assert_eq(InputHint.text(&"ui_cancel", true), "B")
	var count: int = 0
	for e in InputMap.action_get_events(&"ui_accept"):
		if e is InputEventJoypadButton:
			count += 1
	assert_eq(count, 1, "두 번 불러도 한 번만 더해짐")
