extends GutTest


func _weapon(tags: Array[StringName], bonus: float) -> WeaponData:
	var w: WeaponData = WeaponData.new()
	w.trait_tags = tags
	w.trait_bonus = bonus
	return w


func test_trait_applies_when_tag_matches() -> void:
	var w: WeaponData = _weapon([&"slash"], 0.1)
	assert_almost_eq(w.trait_multiplier([&"slash", &"fire"]), 1.1, 0.0001)
	assert_almost_eq(w.trait_multiplier([&"thrust"]), 1.0, 0.0001)
	assert_almost_eq(w.trait_multiplier([]), 1.0, 0.0001, "평타(태그 없음)는 영향 없음")


func test_trait_does_not_stack_for_multiple_tags() -> void:
	var w: WeaponData = _weapon([&"slash", &"fire"], 0.1)
	assert_almost_eq(w.trait_multiplier([&"slash", &"fire"]), 1.1, 0.0001)


func test_weapon_stats_in_data() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for w in run.weapons:
		assert_gt(w.move_speed_scale, 0.0)
		assert_gt(w.attack_speed_scale, 0.0)
		assert_gt(w.damage_scale, 0.0)
		assert_ne(w.trait_name, "")
		assert_true(not w.trait_tags.is_empty() or w.focus_per_hit > 0.0, "고유 특성이 있다")
	assert_gt(run.weapons[2].move_speed_scale, run.weapons[1].move_speed_scale, "활이 지팡이보다 빠르다")


func test_staff_and_bow_have_usable_start_skills() -> void:
	for path in ["res://data/weapons/staff.tres", "res://data/weapons/bow.tres"]:
		var w: WeaponData = load(path)
		assert_false(w.start_skills.is_empty(), "%s 시작 스킬" % path)
		for s in w.start_skills:
			assert_true(s.usable_with(w.weapon_type), "%s의 시작 스킬은 그 무기로 쓸 수 있다" % path)
