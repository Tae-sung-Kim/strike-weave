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
	e = LoadoutSetup.equip_rune(e, 0, "fire", {"fire": 1})["entries"]
	assert_eq(e[0]["rune"], "fire")
	e = LoadoutSetup.equip_skill(e, 0, "")
	assert_eq(e[0]["rune"], "", "칸을 비우면 룬도 사라짐")


func test_equip_rune_consumes_stash() -> void:
	var e: Array = LoadoutSetup.equip_skill(LoadoutSetup.empty(2), 0, "a")
	var stash: Dictionary = {"fire": 2, "water": 1}
	var out: Dictionary = LoadoutSetup.equip_rune(e, 0, "fire", stash)
	assert_eq(out["entries"][0]["rune"], "fire")
	assert_eq(out["stash"]["fire"], 1, "1개 소비")
	assert_eq(stash["fire"], 2, "입력은 그대로")
	var again: Dictionary = LoadoutSetup.equip_rune(out["entries"], 0, "fire", out["stash"])
	assert_eq(again["stash"]["fire"], 1, "같은 룬을 또 박아도 소비 없음")
	var swapped: Dictionary = LoadoutSetup.equip_rune(out["entries"], 0, "water", out["stash"])
	assert_eq(swapped["entries"][0]["rune"], "water")
	assert_false(swapped["stash"].has("water"), "마지막 1개는 키째 사라짐")
	assert_eq(swapped["stash"]["fire"], 1, "박혀 있던 불 룬은 돌아오지 않고 사라짐")


func test_equip_rune_needs_skill_and_stock() -> void:
	var e: Array = LoadoutSetup.empty(2)
	assert_eq(LoadoutSetup.equip_rune(e, 0, "fire", {"fire": 1})["entries"][0]["rune"], "", "스킬 없는 칸")
	e = LoadoutSetup.equip_skill(e, 0, "a")
	assert_eq(LoadoutSetup.equip_rune(e, 0, "fire", {})["entries"][0]["rune"], "", "보관함에 없음")


func test_break_rune_destroys_it() -> void:
	var e: Array = LoadoutSetup.equip_skill(LoadoutSetup.empty(1), 0, "a")
	var out: Dictionary = LoadoutSetup.equip_rune(e, 0, "fire", {"fire": 1})
	var broken: Dictionary = LoadoutSetup.equip_rune(out["entries"], 0, "", out["stash"])
	assert_eq(broken["entries"][0]["rune"], "")
	assert_false(broken["stash"].has("fire"), "돌려받지 못함")


func test_lost_rune_rules() -> void:
	var e: Array = LoadoutSetup.equip_skill(LoadoutSetup.equip_skill(LoadoutSetup.empty(2), 0, "a"), 1, "b")
	e = LoadoutSetup.equip_rune(e, 0, "fire", {"fire": 1})["entries"]
	assert_eq(LoadoutSetup.lost_rune(e, 0, ""), "fire", "칸 비우기")
	assert_eq(LoadoutSetup.lost_rune(e, 0, "c"), "", "다른 스킬로 바꾸면 룬은 칸에 남음")
	assert_eq(LoadoutSetup.lost_rune(e, 1, "a"), "fire", "룬이 박힌 스킬을 다른 칸으로 옮기면 사라짐")
	assert_eq(LoadoutSetup.equip_skill(e, 0, "c")[0]["rune"], "fire")


func test_resolve_skips_locked_and_unknown() -> void:
	var a: SkillData = _skill(&"a")
	var locked: SkillData = _skill(&"b", 100)
	var fire: ElementData = _rune(&"fire")
	var c: SkillData = _skill(&"c")
	var entries: Array = [{"skill": "a", "rune": "fire"}, {"skill": "b", "rune": ""}, {"skill": "zzz", "rune": ""}, {"skill": "c", "rune": ""}, {"skill": "a", "rune": ""}]
	var out: Array[SkillData] = LoadoutSetup.resolve(entries, [a, locked, c] as Array[SkillData], [fire] as Array[ElementData], [])
	assert_eq(out[0].element, fire, "룬은 칸에 박혀 있어 보관함과 상관없음")
	assert_null(out[1], "해금 전")
	assert_null(out[2], "모르는 id")
	assert_null(out[3].element)
	assert_eq(a.element, null, "원본은 그대로")
	assert_null(out[4], "같은 스킬이 두 칸이면 첫 칸만")


func test_fit_pads_and_trims() -> void:
	assert_eq(LoadoutSetup.fit([{"skill": "a", "rune": ""}], 3).size(), 3)
	assert_eq(LoadoutSetup.fit(LoadoutSetup.empty(5), 2).size(), 2)


func test_migrate_loadout_sanitized() -> void:
	var out: Dictionary = SaveData.migrate({"loadouts": {"default": [{"skill": "a", "rune": 5}, 3, {"skill": "b"}]}})
	assert_eq(out["loadouts"]["default"], [{"skill": "a", "rune": ""}, {"skill": "", "rune": ""}, {"skill": "b", "rune": ""}])
	assert_eq(SaveData.migrate({})["loadouts"], {})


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
	var bow: Array[SkillData] = LoadoutSetup.resolve(entries, skills, runes, [], WeaponData.WeaponType.BOW)
	assert_null(bow[0], "검 전용 칸은 활에서 빈 칸")
	assert_eq(bow[1], common)
	assert_eq(LoadoutSetup.resolve(entries, skills, runes, [])[0], sword_only, "검으로 돌아오면 그대로")
	assert_eq(entries[0]["skill"], "s", "장착 기록은 지우지 않음")


func test_no_common_skills_left() -> void:
	# 보스 전리품 스킬은 일부러 모든 무기 공용이라 뺀다.
	var run: RunData = load("res://data/waves/run_default.tres")
	var all: Array[SkillData] = LoadoutSetup.all_skills(run)
	var common_ranged: int = 0
	var common_melee: int = 0
	for s in all:
		if s.weapon_types.is_empty() and s.damage_multiplier > 0.0 and not s.is_trophy():
			if s.range_type == SkillData.RangeType.RANGED:
				common_ranged += 1
			else:
				common_melee += 1
	assert_eq(common_ranged + common_melee, 0, "공통 스킬 없음: 모두 무기 전용")
	assert_lt(LoadoutSetup.usable(all, WeaponData.WeaponType.BOW).size(), all.size(), "검 전용이 활에서 빠진다")


func test_basis_and_rename_keys_exist() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for r in run.fusions:
		assert_not_null(r.result, "조합 결과는 스킬")
	assert_eq(load("res://data/weapons/default.tres").display_name, "WEAPON_DEFAULT")


func test_is_fusion_result() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var recipe: FusionRecipe = run.fusions[0]
	assert_true(LoadoutSetup.is_fusion_result(run, recipe.result), "조합 결과는 표시")
	var plain: int = 0
	for s in LoadoutSetup.all_skills(run):
		if not LoadoutSetup.is_fusion_result(run, s):
			plain += 1
	assert_gt(plain, 0, "원래 스킬은 표시 안 함")


func test_bow_has_own_skills() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var all: Array[SkillData] = LoadoutSetup.all_skills(run)
	var bow_only: int = 0
	for s in all:
		if s.weapon_types.has(WeaponData.WeaponType.BOW):
			bow_only += 1
			assert_eq(s.range_type, SkillData.RangeType.RANGED, "활 전용은 원거리")
			assert_false(s.usable_with(WeaponData.WeaponType.DEFAULT), "검에서는 안 보임")
			assert_true(s.unlock_cost >= 0)
	assert_eq(bow_only, 17, "활 기본 8개 + 새 5개 + 조합 3개 + 고유 속성 1개")


func test_drop_unusable_refunds_hidden_runes() -> void:
	var e: Array = [{"skill": "a", "rune": "fire"}, {"skill": "sword_only", "rune": "ice"}, {"skill": "", "rune": "wind"}, {"skill": "b", "rune": ""}]
	var out: Dictionary = LoadoutSetup.drop_unusable(e, ["a", "b"], {"ice": 1})
	assert_eq(out["entries"][0], {"skill": "a", "rune": "fire"}, "쓸 수 있는 칸은 그대로")
	assert_eq(out["entries"][1], {"skill": "", "rune": ""}, "못 쓰는 스킬 칸은 비움")
	assert_eq(out["entries"][2], {"skill": "", "rune": ""}, "스킬 없는 칸의 룬도 정리")
	assert_eq(out["stash"], {"ice": 2, "wind": 1}, "박혀 있던 룬은 보관함으로 돌아감")
	assert_eq(e[1]["skill"], "sword_only", "입력은 그대로")



func test_rune_put_this_session_returns_when_removed_or_swapped() -> void:
	var saved: Array = LoadoutSetup.fit([{"skill": "slash", "rune": ""}], 5)
	var stash: Dictionary = {"fire": 1, "water": 1}
	var a: Dictionary = LoadoutSetup.equip_rune(saved, 0, "fire", stash)
	assert_eq(a["stash"].get("fire", 0), 0, "박으면 소비")
	assert_true(LoadoutSetup.rune_is_new(a["entries"], 0, a["added"]))
	var b: Dictionary = LoadoutSetup.equip_rune(a["entries"], 0, "", a["stash"], a["added"])
	assert_eq(b["stash"].get("fire", 0), 1, "적용 전에 빼면 돌아옴")
	assert_false(b["added"].has(0))
	var c: Dictionary = LoadoutSetup.equip_rune(a["entries"], 0, "water", a["stash"], a["added"])
	assert_eq(c["stash"].get("fire", 0), 1, "바꾸면 이전 룬이 돌아옴")
	assert_eq(c["stash"].get("water", 0), 0)


func test_saved_rune_is_lost_even_after_skill_swap_in_same_slot() -> void:
	var kept: Array = LoadoutSetup.fit([{"skill": "slash", "rune": "fire"}], 5)
	assert_false(LoadoutSetup.rune_is_new(kept, 0, {}), "저장돼 있던 룬")
	# 같은 칸에서 다른 스킬로 바꿔도 룬은 그대로 저장돼 있던 룬이다.
	var swapped: Array = LoadoutSetup.equip_skill(kept, 0, "thrust")
	assert_eq(swapped[0]["rune"], "fire")
	assert_false(LoadoutSetup.rune_is_new(swapped, 0, {}))
	var d: Dictionary = LoadoutSetup.equip_rune(swapped, 0, "", {}, {})
	assert_eq(d["stash"].get("fire", 0), 0, "저장돼 있던 룬은 빼면 사라짐")
	# 빼고 같은 종류를 새로 넣으면 그건 새 룬이다.
	var again: Dictionary = LoadoutSetup.equip_rune(d["entries"], 0, "fire", {"fire": 1}, d["added"])
	assert_true(LoadoutSetup.rune_is_new(again["entries"], 0, again["added"]))
	var back: Dictionary = LoadoutSetup.equip_rune(again["entries"], 0, "", again["stash"], again["added"])
	assert_eq(back["stash"].get("fire", 0), 1, "새로 넣은 룬은 돌아옴")
