extends GutTest
# LowHealthWarning: 25% 경계에서 켜지고, 회복하거나 쓰러지면 꺼지며 체력 바를 원래대로 돌린다.


func test_shows_only_while_low_and_restores_the_bar() -> void:
	var bar: ProgressBar = add_child_autofree(ProgressBar.new())
	var warning: LowHealthWarning = LowHealthWarning.new()
	warning.bar = bar
	add_child_autofree(warning)
	Events.player_health_changed.emit(26, 100)
	assert_false(warning.visible, "26%")
	Events.player_health_changed.emit(25, 100)
	assert_true(warning.visible, "25%")
	await wait_seconds(0.2)
	assert_lt(bar.self_modulate.a, 1.0, "깜빡이는 중")
	Events.player_health_changed.emit(60, 100)
	assert_false(warning.visible, "회복")
	assert_eq(bar.self_modulate.a, 1.0, "바는 원래대로")
	Events.player_health_changed.emit(10, 100)
	Events.player_health_changed.emit(0, 100)
	assert_false(warning.visible, "쓰러짐")
