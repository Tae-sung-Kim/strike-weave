extends GutTest
# Shield: 앞 부채꼴 막기, 깨는 태그.


func test_front_blocks_side_and_back_do_not() -> void:
	assert_true(Shield.blocks(Vector2.RIGHT, Vector2(10, 0), 120.0), "정면")
	assert_true(Shield.blocks(Vector2.RIGHT, Vector2(10, 5), 120.0), "앞 비스듬히(27도)")
	assert_false(Shield.blocks(Vector2.RIGHT, Vector2(0, 10), 120.0), "옆(90도)")
	assert_false(Shield.blocks(Vector2.RIGHT, Vector2(-10, 0), 120.0), "뒤")


func test_no_shield() -> void:
	assert_false(Shield.blocks(Vector2.RIGHT, Vector2(10, 0), 0.0))
	assert_false(Shield.blocks(Vector2.RIGHT, Vector2.ZERO, 120.0), "겹친 자리")


func test_breaks() -> void:
	var break_tags: Array[StringName] = [&"smash", &"breaker"]
	assert_true(Shield.breaks([&"smash"] as Array[StringName], break_tags))
	assert_true(Shield.breaks([&"shot", &"breaker"] as Array[StringName], break_tags))
	assert_false(Shield.breaks([&"slash"] as Array[StringName], break_tags))
	assert_false(Shield.breaks([&"smash"] as Array[StringName], [] as Array[StringName]))


func test_turn_is_limited_by_speed() -> void:
	assert_almost_eq(Shield.turn(0.0, PI / 2.0, 90.0, 0.5), PI / 4.0, 0.0001, "90도/초 × 0.5초 = 45도")
	assert_almost_eq(Shield.turn(0.0, 0.1, 90.0, 1.0), 0.1, 0.0001, "목표에 닿으면 멈춤")
	assert_almost_eq(Shield.turn(0.0, 1.0, 0.0, 0.016), 1.0, 0.0001, "0 = 즉시")
