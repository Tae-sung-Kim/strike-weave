extends GutTest
# Fusion.find, SkillUnlock.can_fuse, SaveManager.tx.try_fuse: 스킬 조합(메인 화면, 영구).

var a: SkillData
var b: SkillData
var c: SkillData
var out: SkillData
var recipe: FusionRecipe
var recipes: Array[FusionRecipe] = []
var _orig_path: String
var _orig_data: Dictionary


func _skill(id: StringName, cost: int = 0) -> SkillData:
	var s: SkillData = SkillData.new()
	s.id = id
	s.unlock_cost = cost
	return s


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data.duplicate(true)
	SaveManager.save_path = "user://zz_test_fuse.json"
	a = _skill(&"a")
	a.tags = [&"x"]
	b = _skill(&"b", 50)
	b.tags = [&"y"]
	c = _skill(&"c")
	out = _skill(&"ab", 200)
	recipe = FusionRecipe.new()
	recipe.tag_a = &"x"
	recipe.tag_b = &"y"
	recipe.result = out
	recipes = [recipe]


func test_find_by_tags_any_order() -> void:
	assert_eq(Fusion.find(a, b, recipes), recipe)
	assert_eq(Fusion.find(b.duplicate(), a.duplicate(), recipes), recipe, "복사본·순서 무관")
	assert_null(Fusion.find(a, a.duplicate(), recipes), "같은 스킬 둘은 안 됨")
	assert_null(Fusion.find(a, out, recipes), "조합 결과는 재료가 못 됨")
	assert_null(Fusion.find(a, c, recipes))
	assert_null(Fusion.find(a, null, recipes))


func test_can_fuse_needs_materials_cost_and_new_result() -> void:
	assert_true(SkillUnlock.can_fuse(200, recipe, ["b"]))
	assert_false(SkillUnlock.can_fuse(199, recipe, ["b"]), "재화 모자람")


func test_fusion_results() -> void:
	assert_eq(SkillUnlock.fusion_results(recipes), [out] as Array[SkillData])


func test_try_fuse_unlocks_result_keeps_materials_and_saves() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(500)
	SaveManager.data["unlocked_skills"].append("b")
	assert_eq(SaveManager.tx.try_fuse(recipe), Fusion.Result.SUCCESS)
	assert_eq(SaveManager.get_currency(), 300)
	assert_true(SaveManager.unlocked_skill_ids().has("ab"))
	assert_true(SaveManager.unlocked_skill_ids().has("b"), "재료는 그대로")
	assert_eq(SaveManager.tx.try_fuse(recipe), Fusion.Result.CANNOT, "두 번은 안 됨")


func test_default_run_fusions() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_eq(run.fusions.size(), 25, "검 7 + 활 6 + 지팡이 6 + 합성 무기 6")
	for r in run.fusions:
		assert_not_null(r.result)
		assert_gt(r.result.unlock_cost, 0, "조합 결과는 비용이 있어야 해금 판정이 선다")


func after_each() -> void:
	for p in ["user://zz_test_fuse.json", "user://zz_test_fuse.json.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func test_try_fuse_failure_costs_currency_only() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(500)
	SaveManager.data["unlocked_skills"].append("b")
	recipe.success_rate = 0.0
	assert_eq(SaveManager.tx.try_fuse(recipe), Fusion.Result.FAIL)
	assert_eq(SaveManager.get_currency(), 300, "재화는 잃음")
	assert_false(SaveManager.unlocked_skill_ids().has("ab"), "해금 안 됨")
	recipe.success_rate = 1.0
	assert_eq(SaveManager.tx.try_fuse(recipe), Fusion.Result.SUCCESS)


func _rune(id: StringName) -> ElementData:
	var e: ElementData = ElementData.new()
	e.id = id
	return e


func _rune_recipe(x: ElementData, y: ElementData, z: ElementData) -> RuneRecipe:
	var r: RuneRecipe = RuneRecipe.new()
	r.a = x
	r.b = y
	r.result = z
	r.cost = 100
	return r


func test_rune_fusion_conditions() -> void:
	var r: RuneRecipe = _rune_recipe(_rune(&"fire"), _rune(&"bolt"), _rune(&"plasma"))
	assert_false(RuneFusion.can_fuse(999, r, {"fire": 1}), "재료 하나 모자람")
	assert_true(RuneFusion.can_fuse(100, r, {"fire": 1, "bolt": 1}))
	assert_false(RuneFusion.can_fuse(99, r, {"fire": 1, "bolt": 1}), "재화 모자람")
	var same: RuneRecipe = _rune_recipe(_rune(&"water"), _rune(&"water"), _rune(&"ice"))
	assert_false(RuneFusion.can_fuse(999, same, {"water": 1}), "같은 룬은 둘 필요")
	assert_true(RuneFusion.can_fuse(999, same, {"water": 2}))


func test_rune_fusion_consumes_materials_even_on_failure() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(500)
	var fire: ElementData = _rune(&"fire")
	var bolt: ElementData = _rune(&"bolt")
	var r: RuneRecipe = _rune_recipe(fire, bolt, _rune(&"plasma"))
	SaveManager.add_drops([fire, fire, bolt])
	r.success_rate = 0.0
	assert_eq(SaveManager.tx.try_fuse_runes(r), Fusion.Result.FAIL)
	assert_eq(SaveManager.get_currency(), 400, "재화 차감")
	assert_eq(SaveManager.stash_count("runes", &"fire"), 1, "재료 소비")
	assert_eq(SaveManager.stash_count("runes", &"bolt"), 0)
	assert_eq(SaveManager.tx.try_fuse_runes(r), Fusion.Result.CANNOT, "재료 없음")


func test_rune_fusion_success_gives_rune_and_repeats() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(500)
	var fire: ElementData = _rune(&"fire")
	var bolt: ElementData = _rune(&"bolt")
	var r: RuneRecipe = _rune_recipe(fire, bolt, _rune(&"plasma"))
	SaveManager.add_drops([fire, bolt])
	assert_eq(SaveManager.tx.try_fuse_runes(r), Fusion.Result.SUCCESS)
	assert_eq(SaveManager.stash_count("runes", &"plasma"), 1, "결과 룬이 보관함에 들어간다")
	assert_eq(SaveManager.stash_count("runes", &"fire"), 0, "재료 소비")
	SaveManager.add_drops([fire, bolt])
	assert_eq(SaveManager.tx.try_fuse_runes(r), Fusion.Result.SUCCESS, "반복 합성")
	assert_eq(SaveManager.stash_count("runes", &"plasma"), 2)


func test_add_drops_runes_and_skill_shards() -> void:
	SaveManager.data = SaveData.defaults()
	var skill: SkillData = _skill(&"slam")
	SaveManager.add_drops([_rune(&"fire"), skill, skill, _rune(&"fire")])
	assert_eq(SaveManager.stash_count("runes", &"fire"), 2)
	assert_eq(SaveManager.stash_count("shards", &"slam"), 2)


func test_default_recipes_pick_expected_results() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var thrust: SkillData = load("res://data/skills/thrust.tres")
	var slash: SkillData = load("res://data/skills/slash.tres")
	var spin: SkillData = load("res://data/skills/spin_slash.tres")
	assert_eq(Fusion.find(thrust, slash, run.fusions).result.id, &"sweep")
	assert_eq(Fusion.find(thrust, spin, run.fusions).result.id, &"spiral_thrust", "표 앞쪽 규칙이 이김")


func test_skill_upgrade_costs_and_levels() -> void:
	var run: RunData = RunData.new()
	assert_eq(SkillUpgrade.cost(run, 0), 50)
	assert_eq(SkillUpgrade.cost(run, 2), 450)
	assert_true(SkillUpgrade.can_upgrade(run, 50, 1, 0))
	assert_false(SkillUpgrade.can_upgrade(run, 50, 1, 1), "조각·재화 모자람")
	assert_false(SkillUpgrade.can_upgrade(run, 9999, 99, run.skill_max_level), "최대")
	var s: SkillData = _skill(&"s")
	s.damage_multiplier = 2.0
	s.cooldown = 4.0
	var up: SkillData = SkillUpgrade.leveled(s, 2, run)
	assert_almost_eq(up.damage_multiplier, 2.4, 0.001)
	assert_almost_eq(up.cooldown, 3.6, 0.001)
	assert_eq(s.damage_multiplier, 2.0, "원본은 그대로")


func test_try_upgrade_skill_consumes_and_failure_still_consumes() -> void:
	var run: RunData = RunData.new()
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(500)
	SaveManager.add_drops([a, a, a])
	assert_eq(SaveManager.tx.try_upgrade_skill(a, run), Fusion.Result.SUCCESS)
	assert_eq(SaveManager.get_skill_level(a), 1)
	assert_eq(SaveManager.get_currency(), 450)
	assert_eq(SaveManager.stash_count("shards", &"a"), 2)
	run.skill_upgrade_rates = PackedFloat32Array([1.0, 0.0])
	assert_eq(SaveManager.tx.try_upgrade_skill(a, run), Fusion.Result.FAIL)
	assert_eq(SaveManager.get_skill_level(a), 1, "실패하면 그대로")
	assert_eq(SaveManager.stash_count("shards", &"a"), 0, "조각은 사라짐")
	assert_eq(SaveManager.tx.try_upgrade_skill(a, run), Fusion.Result.CANNOT)


func test_new_recipes_resolve() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var s := func(n: String) -> SkillData: return load("res://data/skills/%s.tres" % n)
	assert_eq(Fusion.find(s.call("dash_slash"), s.call("slash"), run.fusions).result.id, &"swift_slash")
	assert_eq(Fusion.find(s.call("slam"), s.call("launch_slash"), run.fusions).result.id, &"quake_smash")
	assert_eq(Fusion.find(s.call("guard"), s.call("thrust"), run.fusions).result.id, &"counter_thrust")


func test_rune_fusion_material_counts() -> void:
	var r: RuneRecipe = _rune_recipe(_rune(&"fire"), _rune(&"bolt"), _rune(&"plasma"))
	r.count_a = 3
	r.count_b = 2
	assert_false(RuneFusion.can_fuse(999, r, {"fire": 2, "bolt": 2}), "불이 모자람")
	assert_false(RuneFusion.can_fuse(999, r, {"fire": 3, "bolt": 1}), "번개가 모자람")
	assert_true(RuneFusion.can_fuse(999, r, {"fire": 3, "bolt": 2}))
	var same: RuneRecipe = _rune_recipe(_rune(&"water"), _rune(&"water"), _rune(&"ice"))
	same.count_a = 2
	same.count_b = 2
	assert_false(RuneFusion.can_fuse(999, same, {"water": 3}), "같은 룬은 개수를 합쳐 4개")
	assert_true(RuneFusion.can_fuse(999, same, {"water": 4}))


func test_rune_fusion_consumes_counts() -> void:
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(500)
	var fire: ElementData = _rune(&"fire")
	var bolt: ElementData = _rune(&"bolt")
	var r: RuneRecipe = _rune_recipe(fire, bolt, _rune(&"plasma"))
	r.count_a = 3
	r.count_b = 2
	for i in 4:
		SaveManager.add_drops([fire])
	SaveManager.add_drops([bolt, bolt, bolt])
	assert_eq(SaveManager.tx.try_fuse_runes(r), Fusion.Result.SUCCESS)
	assert_eq(SaveManager.stash_count("runes", &"fire"), 1)
	assert_eq(SaveManager.stash_count("runes", &"bolt"), 1)
	assert_eq(SaveManager.stash_count("runes", &"plasma"), 1)


func test_default_rune_recipes_are_rare() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for r in run.rune_fusions:
		assert_gt(r.count_a, 1, "합성 룬은 재료를 여러 개 쓴다")
		assert_lt(r.success_rate, 1.0, "실패도 있다")


func test_skill_level_perks_apply_by_level() -> void:
	var run: RunData = RunData.new()
	var melee: SkillData = _skill(&"m")
	melee.area = 40.0
	melee.knockback = 100.0
	assert_eq(SkillUpgrade.perks(melee, run).size(), 3, "범위·넉백·센 타격")
	var low: SkillData = SkillUpgrade.leveled(melee, 2, run)
	assert_almost_eq(low.area, 40.0, 0.001, "3강 전엔 범위 그대로")
	var mid: SkillData = SkillUpgrade.leveled(melee, 5, run)
	assert_almost_eq(mid.area, 46.0, 0.001, "3강 범위 +15%")
	assert_almost_eq(mid.knockback, 130.0, 0.001, "5강 넉백 +30%")
	var top: SkillData = SkillUpgrade.leveled(melee, 8, run)
	assert_almost_eq(top.area, 46.0 * 1.1, 0.001)
	assert_eq(top.hit_strength, SkillData.HitStrength.HEAVY, "8강 센 타격")
	assert_eq(melee.area, 40.0, "원본은 그대로")
	var bolt: SkillData = _skill(&"b")
	bolt.projectile_scene = PackedScene.new()
	assert_eq(SkillUpgrade.perks(bolt, run).size(), 2, "범위 0이면 범위 효과 없음: 관통·센 타격")
	assert_eq(SkillUpgrade.leveled(bolt, 5, run).pierce_count, 1, "5강 관통 +1")


func test_every_perk_text_formats_with_its_value() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for skill in run.skill_pool:
		for perk in SkillUpgrade.perks(skill, run):
			var key: String = tr(perk["key"])
			# 값이 있는 문구는 %가 있어야 하고, 없는 문구(센 타격)는 그대로 보여 준다: 어느 쪽이든 오류 없이 만들어져야 한다.
			var text: String = key % perk["value"] if "%" in key else key
			assert_ne(text, "", "%s 퍼크 문구" % skill.id)


func test_each_weapon_has_two_fusions_made_only_from_its_own_skills() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for type in [WeaponData.WeaponType.BATTLE_MAGE, WeaponData.WeaponType.SNIPER, WeaponData.WeaponType.SCEPTER]:
		var recipes: Array[FusionRecipe] = Fusion.for_weapon(run.fusions, type)
		assert_eq(recipes.size(), 2, "합성 무기 %d의 조합 스킬 2개" % type)
		var own: Array[SkillData] = []
		for s in run.skill_pool:
			if s.weapon_types.has(type) and not s.fused:
				own.append(s)
		assert_eq(own.size(), 8, "자기 기본 스킬 8개(처음 3개 + 새 5개)")
		var found: Dictionary = {}
		for i in own.size():
			for j in range(i + 1, own.size()):
				var r: FusionRecipe = Fusion.find(own[i], own[j], recipes)
				if r != null:
					found[r.result.id] = true
		assert_eq(found.size(), 2, "두 조합이 모두 자기 스킬끼리 만들어질 수 있다")
		for r in recipes:
			assert_true(r.result.fused and r.result.weapon_types.has(type))


func test_weapon_filter_keeps_other_weapons_recipes_out() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var sword_recipes: Array[FusionRecipe] = Fusion.for_weapon(run.fusions, WeaponData.WeaponType.DEFAULT)
	assert_eq(sword_recipes.size(), 7)
	for r in sword_recipes:
		assert_true(r.result.weapon_types.has(WeaponData.WeaponType.DEFAULT))


func test_fused_skills_drop_only_after_being_fused() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var orig: Dictionary = SaveManager.data.duplicate(true)
	SaveManager.data = SaveData.defaults()
	var type: WeaponData.WeaponType = WeaponData.WeaponType.DEFAULT
	for s in RunLoadout.skill_pool(run, type):
		assert_false(s.fused, "%s: 조합 전에는 드랍 풀에 없다" % s.id)
	var sword_fused: Array[SkillData] = []
	for r in Fusion.for_weapon(run.fusions, type):
		sword_fused.append(r.result)
		SaveManager.data["unlocked_skills"].append(String(r.result.id))
	var ids: Array = RunLoadout.skill_pool(run, type).map(func(s: SkillData) -> StringName: return s.id)
	for s in sword_fused:
		assert_true(ids.has(s.id), "%s: 조합한 뒤에는 조각이 드랍된다" % s.id)
	for other in WeaponData.WeaponType.values():
		if other != type:
			for s in RunLoadout.skill_pool(run, other):
				assert_false(sword_fused.has(s), "다른 무기 풀에는 안 나온다")
	SaveManager.data = orig


## 모든 조합 규칙은 그 무기의 조합 재료(조합 결과가 아닌 스킬) 두 개로 실제로 만들 수 있어야 한다(넓은 규칙이 앞에서 가로채지 않게).
func test_every_recipe_is_reachable() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var results: Array[SkillData] = SkillUnlock.fusion_results(run.fusions)
	for r in run.fusions:
		var found: bool = false
		for wt in r.result.weapon_types:
			var recipes: Array[FusionRecipe] = Fusion.for_weapon(run.fusions, wt)
			var mats: Array[SkillData] = []
			for s in run.skill_pool:
				if s.usable_with(wt) and not results.has(s):
					mats.append(s)
			for x in mats:
				for y in mats:
					if Fusion.find(x, y, recipes) == r:
						found = true
		assert_true(found, "만들 수 없는 조합: %s" % r.result.id)
