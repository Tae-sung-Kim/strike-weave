extends GutTest
# DamageCalc.calculate: 근접/원거리 공용 대미지 계산.

func test_base_damage_with_multiplier_one() -> void:
	assert_eq(DamageCalc.calculate(10, 1.0), 10)

func test_skill_multiplier() -> void:
	assert_eq(DamageCalc.calculate(10, 1.5), 15)

func test_bonus_multiplier() -> void:
	assert_eq(DamageCalc.calculate(10, 1.5, 2.0), 30)

func test_rounds_to_nearest() -> void:
	assert_eq(DamageCalc.calculate(10, 1.26), 13)
	assert_eq(DamageCalc.calculate(10, 1.24), 12)

func test_minimum_one_when_hit() -> void:
	assert_eq(DamageCalc.calculate(1, 0.1), 1)

func test_zero_base_damage_is_zero() -> void:
	assert_eq(DamageCalc.calculate(0, 2.0), 0)
