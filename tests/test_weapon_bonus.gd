extends GutTest


func _weapon() -> WeaponData:
	var w: WeaponData = WeaponData.new()
	w.bonus_levels = PackedInt32Array([3, 5, 10])
	w.bonus_kinds = [&"chain_time", &"trait", &"chain_time"]
	w.bonus_values = PackedFloat32Array([1.0, 0.05, 1.0])
	return w


func test_total_counts_only_reached_levels() -> void:
	var w: WeaponData = _weapon()
	assert_almost_eq(WeaponBonus.total(w, 2, WeaponBonus.CHAIN_TIME), 0.0, 0.0001)
	assert_almost_eq(WeaponBonus.total(w, 3, WeaponBonus.CHAIN_TIME), 1.0, 0.0001)
	assert_almost_eq(WeaponBonus.total(w, 10, WeaponBonus.CHAIN_TIME), 2.0, 0.0001)
	assert_almost_eq(WeaponBonus.total(w, 10, WeaponBonus.TRAIT), 0.05, 0.0001)
	assert_almost_eq(WeaponBonus.total(w, 10, WeaponBonus.MOVE), 0.0, 0.0001)
