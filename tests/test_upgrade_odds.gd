extends GutTest
# 연속 실패 보정(Pity), 스킬 강화 단계별 확률, 무기 합성 확률, 기본 확률표.

var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	SaveManager.data = SaveData.defaults()
	SaveManager.save_path = "user://test_odds.json"


func after_each() -> void:
	DirAccess.remove_absolute("user://test_odds.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data



func test_pity_bonus_grows_and_caps() -> void:
	assert_almost_eq(Pity.bonus(0, 0.05, 0.3), 0.0, 0.0001)
	assert_almost_eq(Pity.bonus(3, 0.05, 0.3), 0.15, 0.0001)
	assert_almost_eq(Pity.bonus(20, 0.05, 0.3), 0.3, 0.0001)
	assert_eq(Pity.apply(1.0, 0.3), 1.0, "100%는 그대로")
	assert_almost_eq(Pity.apply(0.9, 0.3), 1.0, 0.0001, "1을 넘지 않는다")


func test_default_weapon_odds_start_100_then_drop_with_penalty_from_11() -> void:
	for id in ["default", "staff", "bow", "scepter", "battle_mage", "sniper"]:
		var w: WeaponData = load("res://data/weapons/%s.tres" % id)
		for lv in 3:
			assert_eq(w.success_rates[lv], 1.0, "%s %d강→%d강 100%%" % [id, lv, lv + 1])
		for lv in range(3, w.success_rates.size()):
			assert_lt(w.success_rates[lv], w.success_rates[lv - 1] + 0.0001, "%s 확률은 내려간다" % id)
		assert_eq(w.drop_from_level, 11, "%s: 10강까지는 실패해도 안 떨어지고, 10강 밑으로 내려가지 않는다" % id)
		assert_lte(w.success_rates[w.success_rates.size() - 1], 0.35, id)


func test_skill_upgrade_rates_100_for_first_three_levels() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for lv in 3:
		assert_eq(SkillUpgrade.success_rate(run, lv), 1.0)
	assert_lt(SkillUpgrade.success_rate(run, 3), 1.0)
	assert_almost_eq(SkillUpgrade.success_rate(run, 7), 0.5, 0.0001)
	assert_almost_eq(SkillUpgrade.success_rate(run, 7, 0.2), 0.7, 0.0001, "보정이 더해진다")


func test_fail_streak_counts_and_resets_on_success() -> void:
	var w: WeaponData = WeaponData.new()
	w.id = &"t"
	w.max_level = 5
	w.upgrade_costs = PackedInt32Array([1, 1, 1, 1, 1])
	w.success_rates = PackedFloat32Array([0.0, 1.0])
	SaveManager.data["currency"] = 100
	var run: RunData = RunData.new()
	# 보정(+5%)이 붙어도 두 번 다 실패하도록, 처음 두 난수가 0.2 이상인 시드를 고른다(무작위라 가끔 성공하던 불안정 제거).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var seed_value: int = 1
	while true:
		rng.seed = seed_value
		if rng.randf() >= 0.2 and rng.randf() >= 0.2:
			break
		seed_value += 1
	rng.seed = seed_value
	assert_eq(SaveManager.tx.try_upgrade_weapon(w, rng, run), WeaponUpgrade.Result.FAIL)
	assert_eq(SaveManager.tx.try_upgrade_weapon(w, rng, run), WeaponUpgrade.Result.FAIL)
	assert_eq(SaveManager.tx.fail_streak("w:t"), 2)
	assert_almost_eq(SaveManager.tx.pity_bonus("w:t", run), 0.1, 0.0001)
	w.success_rates = PackedFloat32Array([1.0])
	assert_eq(SaveManager.tx.try_upgrade_weapon(w, null, run), WeaponUpgrade.Result.SUCCESS)
	assert_eq(SaveManager.tx.fail_streak("w:t"), 0)


func test_weapon_fusion_can_fail_and_keeps_ingredients() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var r: WeaponRecipe = run.weapon_recipes[0].duplicate()
	assert_almost_eq(r.success_rate, 0.6, 0.0001)
	r.success_rate = 0.0
	SaveManager.data["currency"] = r.cost + 10
	SaveManager.data["unlocked_weapons"] = ["staff"]
	SaveManager.data["weapon_levels"] = {String(r.a.id): r.min_level, String(r.b.id): r.min_level}
	SaveManager.data["weapon_stages"] = {String(r.a.id): {"unlocked": r.min_stage + 1, "selected": 0}, String(r.b.id): {"unlocked": r.min_stage + 3, "selected": 0}}
	assert_eq(SaveManager.tx.try_fuse_weapon(r), Fusion.Result.FAIL)
	assert_eq(SaveManager.get_currency(), 10, "실패해도 재화는 든다")
	assert_false(SaveManager.unlocked_weapon_ids().has(String(r.result.id)))
	assert_eq(SaveManager.get_weapon_level(r.a), r.min_level)


func test_skill_fusion_recipes_are_not_always_success() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for r in run.fusions:
		assert_between(r.success_rate, 0.6, 0.95, String(r.result.id))


func test_migrate_upgrade_fails() -> void:
	assert_eq(SaveData.migrate({"version": 16})["upgrade_fails"], {})
	assert_eq(SaveData.migrate({"version": 16, "upgrade_fails": {"w:staff": 3, "s:x": -2, "bad": "z"}})["upgrade_fails"], {"w:staff": 3})
