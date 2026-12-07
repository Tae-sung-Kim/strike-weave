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
	assert_true(Shield.breaks([&"smash"] as Array[StringName], &"smash"))
	assert_false(Shield.breaks([&"slash"] as Array[StringName], &"smash"))
	assert_false(Shield.breaks([&"smash"] as Array[StringName], &""))
