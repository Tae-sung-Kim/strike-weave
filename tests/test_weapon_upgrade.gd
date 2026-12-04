extends GutTest
# WeaponUpgrade: 강화 단계 → 대미지·비용.

var w: WeaponData


func before_each() -> void:
	w = WeaponData.new()
	w.base_damage = 10
	w.damage_per_level = 2
	w.max_level = 5
	w.upgrade_costs = PackedInt32Array([50, 100, 200, 350, 500])


func test_damage() -> void:
	assert_eq(WeaponUpgrade.damage(w, 0), 10)
	assert_eq(WeaponUpgrade.damage(w, 5), 20)
	assert_eq(WeaponUpgrade.damage(w, 9), 20, "최대 단계로 자름")


func test_cost() -> void:
	assert_eq(WeaponUpgrade.cost(w, 0), 50)
	assert_eq(WeaponUpgrade.cost(w, 4), 500)
	assert_eq(WeaponUpgrade.cost(w, 5), -1, "최대")
	assert_eq(WeaponUpgrade.cost(w, -1), -1)


func test_cost_table_too_short() -> void:
	w.upgrade_costs = PackedInt32Array([50])
	assert_eq(WeaponUpgrade.cost(w, 1), -1)


func test_can_upgrade() -> void:
	assert_true(WeaponUpgrade.can_upgrade(50, w, 0))
	assert_false(WeaponUpgrade.can_upgrade(49, w, 0))
	assert_false(WeaponUpgrade.can_upgrade(9999, w, 5))
