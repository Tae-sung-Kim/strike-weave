extends GutTest
# 무기 합성: 조건 판정, 1단계 규칙, 합성 무기의 스킬 호환.

var _run: RunData = load("res://data/waves/run_default.tres")


func _recipe(i: int = 0) -> WeaponRecipe:
	return _run.weapon_recipes[i]


func test_can_fuse_needs_levels_currency_and_ingredients() -> void:
	var r: WeaponRecipe = _recipe()
	var owned: Array = ["staff"]
	assert_true(WeaponFusion.can_fuse(r.cost, r, owned, r.min_level, r.min_level))
	assert_false(WeaponFusion.can_fuse(r.cost - 1, r, owned, r.min_level, r.min_level), "재화 부족")
	assert_false(WeaponFusion.can_fuse(r.cost, r, owned, r.min_level - 1, r.min_level), "레벨 부족")
	assert_false(WeaponFusion.can_fuse(r.cost, r, [], r.min_level, r.min_level), "재료 무기 없음(지팡이 미해금)")
	assert_false(WeaponFusion.can_fuse(r.cost, r, ["staff", "battle_mage"], r.min_level, r.min_level), "이미 가짐")


func test_recipes_follow_one_level_rule() -> void:
	assert_false(WeaponFusion.result_is_ingredient(_run.weapon_recipes))
	for r in _run.weapon_recipes:
		assert_true(_run.weapons.has(r.result), "결과 무기는 카드 목록에 있어야 함")
		assert_eq(WeaponFusion.find_for(_run.weapon_recipes, r.result), r)


func test_fused_weapon_uses_parent_skills() -> void:
	var sword_skill: SkillData = SkillData.new()
	sword_skill.weapon_types = [WeaponData.WeaponType.DEFAULT]
	var bow_skill: SkillData = SkillData.new()
	bow_skill.weapon_types = [WeaponData.WeaponType.BOW]
	assert_true(sword_skill.usable_with(WeaponData.WeaponType.BATTLE_MAGE))
	assert_false(bow_skill.usable_with(WeaponData.WeaponType.BATTLE_MAGE))
	assert_true(bow_skill.usable_with(WeaponData.WeaponType.SNIPER))
	assert_false(sword_skill.usable_with(WeaponData.WeaponType.SNIPER))


func test_scepter_uses_sword_and_bow_skills() -> void:
	var sword_skill: SkillData = SkillData.new()
	sword_skill.weapon_types = [WeaponData.WeaponType.DEFAULT]
	var staff_skill: SkillData = SkillData.new()
	staff_skill.weapon_types = [WeaponData.WeaponType.STAFF]
	assert_true(sword_skill.usable_with(WeaponData.WeaponType.SCEPTER))
	assert_false(staff_skill.usable_with(WeaponData.WeaponType.SCEPTER))


func test_each_weapon_has_shape_and_matching_accent_colors() -> void:
	for w in _run.weapons:
		assert_gt(w.blade_polygon.size(), 4, "%s 칼날 모양" % w.id)
		assert_eq(w.accent_colors.size(), w.accent_polygons.size(), "%s 장식 색 개수" % w.id)
