extends GutTest


func test_buffer_remembers_within_window() -> void:
	var b: InputBuffer = InputBuffer.new()
	b.press(&"skill_1", 1.0)
	assert_true(b.has_recent(&"skill_1", 1.1, 0.12))
	assert_false(b.has_recent(&"skill_1", 1.2, 0.12), "창이 지나면 잊는다")
	assert_false(b.has_recent(&"skill_2", 1.0, 0.12))


func test_consume_uses_once() -> void:
	var b: InputBuffer = InputBuffer.new()
	b.press(&"dodge", 1.0)
	assert_true(b.consume(&"dodge", 1.05, 0.12))
	assert_false(b.consume(&"dodge", 1.06, 0.12), "한 번 눌러 한 번만")


func test_cancel_window() -> void:
	assert_true(ActionCancel.can_act(0.0, 0.3, 0.7), "모션이 끝났으면 가능")
	assert_false(ActionCancel.can_act(0.3, 0.3, 0.7), "막 시작")
	assert_false(ActionCancel.can_act(0.12, 0.3, 0.7), "70% 전")
	assert_true(ActionCancel.can_act(0.09, 0.3, 0.7), "70% 지남")
	assert_false(ActionCancel.can_act(0.01, 0.3, 1.0), "1이면 끝까지 기다린다")
