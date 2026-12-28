extends GutTest
# 무기 합성: 조건 판정, 1단계 규칙, 합성 무기의 스킬 호환.

var _run: RunData = load("res://data/waves/run_default.tres")


func _recipe(i: int = 0) -> WeaponRecipe:
	return _run.weapon_recipes[i]


func test_can_fuse_needs_levels_currency_and_ingredients() -> void:
	var r: WeaponRecipe = _recipe()
	var owned: Array = ["staff"]
	assert_true(WeaponFusion.can_fuse(r.cost, r, owned, r.min_level, r.min_level, r.min_stage + 1, r.min_stage + 1))
	assert_false(WeaponFusion.can_fuse(r.cost - 1, r, owned, r.min_level, r.min_level, r.min_stage + 1, r.min_stage + 1), "재화 부족")
	assert_false(WeaponFusion.can_fuse(r.cost, r, owned, r.min_level - 1, r.min_level, r.min_stage + 1, r.min_stage + 1), "레벨 부족")
	assert_false(WeaponFusion.can_fuse(r.cost, r, owned, r.min_level, r.min_level, r.min_stage, r.min_stage + 1), "단계 부족")
	assert_false(WeaponFusion.can_fuse(r.cost, r, [], r.min_level, r.min_level, r.min_stage + 1, r.min_stage + 1), "재료 무기 없음(지팡이 미해금)")
	assert_false(WeaponFusion.can_fuse(r.cost, r, ["staff", "battle_mage"], r.min_level, r.min_level, r.min_stage + 1, r.min_stage + 1), "이미 가짐")


func test_recipes_follow_one_level_rule() -> void:
	for r in _run.weapon_recipes:
		for other in _run.weapon_recipes:
			assert_false(r.result in [other.a, other.b], "결과 무기는 다른 레시피의 재료가 아님")
		assert_true(_run.weapons.has(r.result), "결과 무기는 카드 목록에 있어야 함")
		assert_eq(WeaponFusion.find_for(_run.weapon_recipes, r.result), r)


func test_each_weapon_uses_only_its_own_skills() -> void:
	var types: Array = [WeaponData.WeaponType.DEFAULT, WeaponData.WeaponType.BOW, WeaponData.WeaponType.STAFF, WeaponData.WeaponType.BATTLE_MAGE, WeaponData.WeaponType.SNIPER, WeaponData.WeaponType.SCEPTER]
	for weapon in types:
		for skill_type in types:
			var skill: SkillData = SkillData.new()
			skill.weapon_types = [skill_type]
			assert_eq(skill.usable_with(weapon), weapon == skill_type, "%s / %s" % [weapon, skill_type])


func test_fused_start_skills_are_usable() -> void:
	for w in _run.weapons:
		for s in w.start_skills:
			assert_true(s.usable_with(w.weapon_type), "%s 시작 스킬" % w.id)


func test_each_weapon_has_shape_and_matching_accent_colors() -> void:
	for w in _run.weapons:
		assert_gt(w.blade_polygon.size(), 4, "%s 칼날 모양" % w.id)
		assert_eq(w.accent_colors.size(), w.accent_polygons.size(), "%s 장식 색 개수" % w.id)


func test_exclusive_skills_in_pool_and_dual_tagged() -> void:
	var counts: Dictionary = {}
	for s in _run.skill_pool:
		for t in [WeaponData.WeaponType.BATTLE_MAGE, WeaponData.WeaponType.SNIPER, WeaponData.WeaponType.SCEPTER]:
			if s.weapon_types.has(t):
				counts[t] = counts.get(t, 0) + 1
				assert_true(s.tags.has(&"magic"), "%s 마법 태그" % s.id)
	for t in [WeaponData.WeaponType.BATTLE_MAGE, WeaponData.WeaponType.SNIPER, WeaponData.WeaponType.SCEPTER]:
		assert_eq(counts.get(t, 0), 8, "합성 전용 기본 스킬 3개 + 새 5개")


func test_exclusive_skill_marked() -> void:
	var own: SkillData = SkillData.new()
	own.display_name = "X"
	own.weapon_types = [WeaponData.WeaponType.SNIPER]
	assert_true(own.is_exclusive())
	assert_true(own.title().begins_with(SkillData.EXCLUSIVE_MARK))
	var plain: SkillData = SkillData.new()
	plain.weapon_types = [WeaponData.WeaponType.BOW]
	assert_false(plain.is_exclusive())
	assert_false(plain.title().begins_with(SkillData.EXCLUSIVE_MARK))


func test_grouped_order_puts_fused_after_family() -> void:
	var ids: Array = []
	for w in WeaponSelect.grouped(_run.weapons):
		ids.append(String(w.id))
	assert_eq(ids, ["default", "battle_mage", "staff", "scepter", "bow", "sniper"])


func test_list_text_skips_tag_equal_to_name_and_marks() -> void:
	var s: SkillData = load("res://data/skills/slash.tres")
	assert_eq(s.list_text(), s.title(), "이름과 같은 태그는 안 붙음")
	var fused: SkillData = load("res://data/skills/arcane_wave.tres")
	assert_true(fused.title().begins_with(SkillData.FUSED_MARK))
	assert_false(fused.title(false).begins_with(SkillData.FUSED_MARK))
	assert_true((load("res://data/weapons/battle_mage.tres") as WeaponData).name_text().begins_with(SkillData.FUSED_MARK))
	assert_false((load("res://data/weapons/default.tres") as WeaponData).name_text().begins_with(SkillData.FUSED_MARK))
	assert_true((load("res://data/elements/ice.tres") as ElementData).name_text().begins_with(SkillData.FUSED_MARK))
	assert_false((load("res://data/elements/fire.tres") as ElementData).name_text().begins_with(SkillData.FUSED_MARK))


func test_exclusive_skills_have_own_projectile_shapes() -> void:
	var common: Array[String] = ["res://scenes/projectiles/sword_wave.tscn", "res://scenes/projectiles/dagger.tscn", "res://scenes/projectiles/magic_bolt.tscn"]
	for id in ["spell_wave", "arcane_pierce_shot", "arcane_scatter", "phantom_blades", "arcane_ricochet"]:
		var s: SkillData = load("res://data/skills/%s.tres" % id)
		assert_false(common.has(s.projectile_scene.resource_path), "%s는 전용 투사체 씬" % id)
