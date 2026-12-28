extends GutTest
# WeaponUpgrade: 강화 단계 → 대미지·비용·성공 확률·결과·적 배율.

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


## 확률을 0·1로 두면 결과가 정해진다(seed는 재현용).
func _rng() -> RandomNumberGenerator:
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = 1
	return r


func test_success_rate_defaults_to_one() -> void:
	assert_eq(WeaponUpgrade.success_rate(w, 0), 1.0, "표가 비면 항상 성공")
	w.success_rates = PackedFloat32Array([1.0, 0.5])
	assert_eq(WeaponUpgrade.success_rate(w, 1), 0.5)
	assert_eq(WeaponUpgrade.success_rate(w, 2), 1.0, "표가 모자라면 1")


func test_roll_success_fail_drop() -> void:
	w.max_level = 10
	w.drop_from_level = 6
	w.success_rates = PackedFloat32Array([1, 1, 1, 0, 0, 0, 0, 0, 0, 0])
	assert_eq(WeaponUpgrade.roll(w, 0, _rng()), WeaponUpgrade.Result.SUCCESS)
	assert_eq(WeaponUpgrade.roll(w, 5, _rng()), WeaponUpgrade.Result.FAIL, "기준 단계 아래는 재화만 잃음")
	assert_eq(WeaponUpgrade.roll(w, 6, _rng()), WeaponUpgrade.Result.DROP, "기준 단계부터 하락")


func test_roll_never_drops_below_zero() -> void:
	w.drop_from_level = 0
	w.success_rates = PackedFloat32Array([0])
	assert_eq(WeaponUpgrade.roll(w, 0, _rng()), WeaponUpgrade.Result.FAIL)


func test_next_level() -> void:
	assert_eq(WeaponUpgrade.next_level(6, WeaponUpgrade.Result.SUCCESS), 7)
	assert_eq(WeaponUpgrade.next_level(6, WeaponUpgrade.Result.FAIL), 6)
	assert_eq(WeaponUpgrade.next_level(6, WeaponUpgrade.Result.DROP), 5)


func test_enemy_power_matches_weapon_ratio() -> void:
	assert_eq(WeaponUpgrade.enemy_power(w, 0), 1.0)
	assert_almost_eq(WeaponUpgrade.enemy_power(w, 5), 2.0, 0.001, "대미지 10 → 20")
	w.enemies_scale_with_level = false
	assert_eq(WeaponUpgrade.enemy_power(w, 5), 1.0)


func test_default_weapon_data() -> void:
	var d: WeaponData = load("res://data/weapons/default.tres")
	assert_eq(d.max_level, 20)
	assert_eq(d.upgrade_costs.size(), d.max_level, "단계마다 비용")
	assert_eq(d.success_rates.size(), d.max_level, "단계마다 성공률")


func test_all_weapons_tables_match_max_level() -> void:
	for id in ["default", "bow", "staff"]:
		var w: WeaponData = load("res://data/weapons/%s.tres" % id)
		assert_eq(w.upgrade_costs.size(), w.max_level, "%s 비용 수" % id)
		assert_eq(w.success_rates.size(), w.max_level, "%s 성공률 수" % id)
		assert_eq(w.bonus_levels.size(), w.bonus_kinds.size(), "%s 보너스 종류 수" % id)
		assert_eq(w.bonus_levels.size(), w.bonus_values.size(), "%s 보너스 값 수" % id)


## 12·15·18강은 한 번 닿으면 실패해도 안 떨어진다(2026-12-28 사용자).
func test_hold_levels_do_not_drop() -> void:
	for id in ["default", "staff", "bow", "scepter", "battle_mage", "sniper"]:
		var w: WeaponData = load("res://data/weapons/%s.tres" % id)
		for level in w.max_level:
			assert_eq(WeaponUpgrade.drops_on_fail(w, level), level in [11, 13, 14, 16, 17, 19], "%s %d강" % [id, level])
