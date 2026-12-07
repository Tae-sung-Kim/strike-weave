extends GutTest
# LoadoutSetup: 영구 스킬 칸 장착 규칙과 판 시작 칸 해석.


func _skill(id: StringName, cost: int = 0) -> SkillData:
	var s: SkillData = SkillData.new()
	s.id = id
	s.unlock_cost = cost
	return s


func _rune(id: StringName) -> ElementData:
	var e: ElementData = ElementData.new()
	e.id = id
	return e


func test_equip_skill_moves_between_slots() -> void:
	var e: Array = LoadoutSetup.empty(3)
	e = LoadoutSetup.equip_skill(e, 0, "slash")
	e = LoadoutSetup.equip_skill(e, 2, "slash")
	assert_eq(e[0]["skill"], "", "같은 스킬은 한 칸에만")
	assert_eq(e[2]["skill"], "slash")


func test_clearing_skill_removes_rune() -> void:
	var e: Array = LoadoutSetup.equip_skill(LoadoutSetup.empty(2), 0, "slash")
	e = LoadoutSetup.equip_rune(e, 0, "fire", {"fire": 1})
	assert_eq(e[0]["rune"], "fire")
	e = LoadoutSetup.equip_skill(e, 0, "")
	assert_eq(e[0]["rune"], "")


func test_rune_needs_skill_and_stock() -> void:
	var e: Array = LoadoutSetup.empty(2)
	assert_eq(LoadoutSetup.equip_rune(e, 0, "fire", {"fire": 1})[0]["rune"], "", "스킬 없는 칸")
	e = LoadoutSetup.equip_skill(LoadoutSetup.equip_skill(e, 0, "a"), 1, "b")
	e = LoadoutSetup.equip_rune(e, 0, "fire", {"fire": 1})
	e = LoadoutSetup.equip_rune(e, 1, "fire", {"fire": 1})
	assert_eq(e[1]["rune"], "", "한 개뿐이라 두 칸엔 못 끼움")
	assert_eq(LoadoutSetup.rune_available(e, 1, "fire", {"fire": 1}), 0)
	assert_eq(LoadoutSetup.rune_available(e, 0, "fire", {"fire": 1}), 1, "자기 칸이 쓰는 건 셈에서 뺌")


func test_resolve_skips_locked_unknown_and_missing_runes() -> void:
	var a: SkillData = _skill(&"a")
	var locked: SkillData = _skill(&"b", 100)
	var fire: ElementData = _rune(&"fire")
	var c: SkillData = _skill(&"c")
	var entries: Array = [{"skill": "a", "rune": "fire"}, {"skill": "b", "rune": ""}, {"skill": "zzz", "rune": ""}, {"skill": "c", "rune": "fire"}, {"skill": "a", "rune": ""}]
	var out: Array[SkillData] = LoadoutSetup.resolve(entries, [a, locked, c] as Array[SkillData], [fire] as Array[ElementData], [], {"fire": 1})
	assert_eq(out[0].element, fire)
	assert_null(out[1], "해금 전")
	assert_null(out[2], "모르는 id")
	assert_null(out[3].element, "룬은 보관 개수만큼만")
	assert_eq(a.element, null, "원본은 그대로")
	assert_null(out[4], "같은 스킬이 두 칸이면 첫 칸만")


func test_fit_pads_and_trims() -> void:
	assert_eq(LoadoutSetup.fit([{"skill": "a", "rune": ""}], 3).size(), 3)
	assert_eq(LoadoutSetup.fit(LoadoutSetup.empty(5), 2).size(), 2)


func test_migrate_loadout_sanitized() -> void:
	var out: Dictionary = SaveData.migrate({"loadout": [{"skill": "a", "rune": 5}, 3, {"skill": "b"}]})
	assert_eq(out["loadout"], [{"skill": "a", "rune": ""}, {"skill": "", "rune": ""}, {"skill": "b", "rune": ""}])
	assert_eq(SaveData.migrate({})["loadout"], [])


func test_weapon_specific_skill_filter() -> void:
	var common: SkillData = SkillData.new()
	common.id = &"c"
	var sword_only: SkillData = SkillData.new()
	sword_only.id = &"s"
	sword_only.weapon_types = [WeaponData.WeaponType.DEFAULT] as Array[WeaponData.WeaponType]
	assert_true(common.usable_with(WeaponData.WeaponType.BOW), "공통은 어느 무기든")
	assert_true(sword_only.usable_with(WeaponData.WeaponType.DEFAULT))
	assert_false(sword_only.usable_with(WeaponData.WeaponType.BOW))
	var skills: Array[SkillData] = [common, sword_only]
	assert_eq(LoadoutSetup.usable(skills, WeaponData.WeaponType.BOW).size(), 1)
	var entries: Array = [{"skill": "s", "rune": ""}, {"skill": "c", "rune": ""}]
	var runes: Array[ElementData] = []
	var bow: Array[SkillData] = LoadoutSetup.resolve(entries, skills, runes, [], {}, WeaponData.WeaponType.BOW)
	assert_null(bow[0], "검 전용 칸은 활에서 빈 칸")
	assert_eq(bow[1], common)
	assert_eq(LoadoutSetup.resolve(entries, skills, runes, [], {})[0], sword_only, "검으로 돌아오면 그대로")
	assert_eq(entries[0]["skill"], "s", "장착 기록은 지우지 않음")


func test_default_skills_split_common_and_sword() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var all: Array[SkillData] = LoadoutSetup.all_skills(run)
	var common_ranged: int = 0
	var common_melee: int = 0
	for s in all:
		if s.weapon_types.is_empty() and s.damage_multiplier > 0.0:
			if s.range_type == SkillData.RangeType.RANGED:
				common_ranged += 1
			else:
				common_melee += 1
	assert_gt(common_ranged, 0, "활·지팡이도 쓸 공통 원거리 스킬이 있다")
	assert_gt(common_melee, 0)
	assert_lt(LoadoutSetup.usable(all, WeaponData.WeaponType.BOW).size(), all.size(), "검 전용이 활에서 빠진다")


func test_basis_and_rename_keys_exist() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for r in run.fusions:
		assert_not_null(r.result, "조합 결과는 스킬")
	assert_eq(load("res://data/weapons/default.tres").display_name, "WEAPON_DEFAULT")
