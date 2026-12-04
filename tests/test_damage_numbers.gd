extends GutTest
# DamageNumbers: 배율별 색·크기, 다 쓴 Label을 다시 쓰는지, damage_dealt 시그널로 뜨는지.

var numbers: DamageNumbers


func before_each() -> void:
	numbers = DamageNumbers.new()
	add_child_autofree(numbers)


func test_style_by_multiplier() -> void:
	assert_eq(numbers.color_for(1.0), numbers.normal_color)
	assert_eq(numbers.color_for(1.5), numbers.bonus_color)
	assert_eq(numbers.color_for(0.7), numbers.penalty_color)
	assert_eq(numbers.font_size_for(1.0), numbers.normal_font_size)
	assert_gt(numbers.font_size_for(2.0), numbers.font_size_for(1.0), "보너스는 크게")
	assert_lt(numbers.font_size_for(0.5), numbers.font_size_for(1.0), "감소는 작게")


func test_shows_amount_at_hit_position() -> void:
	numbers.show_damage(42, Vector2(100, 50), 1.0)
	assert_eq(numbers.get_child_count(), 1)
	var label: Label = numbers.get_child(0)
	assert_eq(label.text, "42")
	assert_eq(label.position, Vector2(100, 50) + numbers.start_offset)


func test_reuses_finished_label() -> void:
	numbers.show_damage(10, Vector2.ZERO, 1.0)
	var first: Label = numbers.get_child(0)
	await wait_seconds(numbers.rise_time + numbers.fall_time + 0.2)
	assert_false(first.visible, "끝나면 숨김")
	numbers.show_damage(20, Vector2.ZERO, 2.0)
	assert_eq(numbers.get_child_count(), 1, "새로 만들지 않음")
	assert_true(first.visible)
	assert_eq(first.text, "20")


func test_listens_to_damage_dealt() -> void:
	Events.damage_dealt.emit(7, Vector2.ZERO, 1.0, false)
	assert_eq(numbers.get_child_count(), 1)


func test_falls_from_apex_not_from_start() -> void:
	numbers.show_damage(5, Vector2.ZERO, 1.0)
	var label: Label = numbers.get_child(0)
	var start_y: float = numbers.start_offset.y
	var apex: float = start_y - numbers.jump_height
	await wait_seconds(numbers.rise_time + numbers.fall_time * 0.3)
	assert_between(label.position.y, apex - 0.5, apex + numbers.fall_distance + 0.5, "정점에서 떨어지는 중(시작 높이로 튀지 않음)")
