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
