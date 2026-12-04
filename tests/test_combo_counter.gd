extends GutTest
# ComboCounter: 이어지기, 시간 초과로 끊기기.


func test_chain_and_break() -> void:
	var c: ComboCounter = ComboCounter.new(3.0)
	assert_eq(c.count(0.0), 0, "시작 0")
	assert_eq(c.hit(1.0), 1)
	assert_eq(c.hit(3.5), 2)
	assert_eq(c.hit(6.5), 3, "정확히 3초 차이는 이어짐")
	assert_eq(c.count(9.0), 3)
	assert_eq(c.count(9.6), 0, "3초 넘으면 끊김")
	assert_eq(c.hit(10.0), 1, "끊긴 뒤 다시 1")


func test_reset() -> void:
	var c: ComboCounter = ComboCounter.new(3.0)
	c.hit(0.0)
	c.hit(0.5)
	c.reset()
	assert_eq(c.count(0.6), 0)
