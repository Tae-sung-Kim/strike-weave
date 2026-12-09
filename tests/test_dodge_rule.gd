extends GutTest


func test_direction_per_kind() -> void:
	assert_eq(DodgeRule.direction(WeaponData.DodgeKind.ROLL, 0.0), Vector2.RIGHT)
	assert_almost_eq(DodgeRule.direction(WeaponData.DodgeKind.BACKSTEP, 0.0).x, -1.0, 0.0001, "뒷걸음은 반대 방향")
	assert_eq(DodgeRule.direction(WeaponData.DodgeKind.BLINK, 0.0), Vector2.RIGHT)


func test_blink_look_and_defaults() -> void:
	assert_eq(DodgeRule.squash(WeaponData.DodgeKind.BLINK, Vector2(1.3, 0.7)), Vector2.ONE)
	assert_eq(DodgeRule.squash(WeaponData.DodgeKind.ROLL, Vector2(1.3, 0.7)), Vector2(1.3, 0.7))
	assert_almost_eq(DodgeRule.alpha(WeaponData.DodgeKind.BLINK, 0.5), DodgeRule.BLINK_ALPHA, 0.0001)
	assert_almost_eq(DodgeRule.alpha(WeaponData.DodgeKind.BACKSTEP, 0.5), 0.5, 0.0001)


func test_weapon_dodge_values() -> void:
	var sword: WeaponData = load("res://data/weapons/default.tres")
	assert_eq(sword.dodge_kind, WeaponData.DodgeKind.ROLL, "검은 구르기")
	assert_almost_eq(sword.dodge_cooldown, 1.6, 0.0001)
	assert_eq((load("res://data/weapons/bow.tres") as WeaponData).dodge_kind, WeaponData.DodgeKind.BACKSTEP)
	var staff: WeaponData = load("res://data/weapons/staff.tres")
	assert_eq(staff.dodge_kind, WeaponData.DodgeKind.BLINK)
	assert_true(staff.dodge_speed * staff.dodge_time > 60.0, "순간이동은 구르기보다 멀리")
