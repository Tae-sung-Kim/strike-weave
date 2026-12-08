extends GutTest


func test_stacks_continue_on_same_target_in_time() -> void:
	assert_eq(FocusStack.stacks(3, true, 1.0, 2.0), 3)
	assert_eq(FocusStack.stacks(3, true, 2.0, 2.0), 3, "경계는 이어 감")


func test_stacks_reset_on_other_target_or_timeout() -> void:
	assert_eq(FocusStack.stacks(3, false, 0.1, 2.0), 0)
	assert_eq(FocusStack.stacks(3, true, 2.1, 2.0), 0)


func test_multiplier_grows_and_caps() -> void:
	assert_almost_eq(FocusStack.multiplier(0, 0.05, 0.2), 1.0, 0.0001)
	assert_almost_eq(FocusStack.multiplier(2, 0.05, 0.2), 1.1, 0.0001)
	assert_almost_eq(FocusStack.multiplier(10, 0.05, 0.2), 1.2, 0.0001, "최대 +20%")
