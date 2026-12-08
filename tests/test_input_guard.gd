extends GutTest


func test_blocks_until_delay_passes() -> void:
	assert_false(InputGuard.is_open_for_input(1000, 1200, 0.5))
	assert_true(InputGuard.is_open_for_input(1000, 1500, 0.5))
	assert_true(InputGuard.is_open_for_input(1000, 3000, 0.5))


func test_zero_delay_always_open() -> void:
	assert_true(InputGuard.is_open_for_input(1000, 1000, 0.0))
