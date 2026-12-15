extends GutTest
# Difficulty 규칙과 세이브 v9 변환, 기본 단계 목록.


func test_unlocked_after_only_on_victory_at_top_tier() -> void:
	assert_eq(Difficulty.unlocked_after(0, 0, 5, true), 1, "맨 위 단계를 이기면 다음이 열림")
	assert_eq(Difficulty.unlocked_after(2, 2, 5, false), 2, "지면 그대로")
	assert_eq(Difficulty.unlocked_after(3, 1, 5, true), 3, "낮은 단계 승리는 안 올림")
	assert_eq(Difficulty.unlocked_after(4, 4, 5, true), 4, "목록 끝을 넘지 않음")


func test_clamp_tier() -> void:
	assert_eq(Difficulty.clamp_tier(9, 5), 4)
	assert_eq(Difficulty.clamp_tier(-1, 5), 0)
	assert_eq(Difficulty.clamp_tier(3, 0), 0)


func test_default_tiers_grow() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_eq(run.difficulties.size(), 5)
	assert_eq(run.difficulties[0].power_bonus, 0.0)
	assert_eq(run.difficulties[0].reward_scale, 1.0)
	for i in range(1, run.difficulties.size()):
		assert_gt(run.difficulties[i].power_bonus, run.difficulties[i - 1].power_bonus)
		assert_gt(run.difficulties[i].reward_scale, run.difficulties[i - 1].reward_scale)


func test_migrate_tiers() -> void:
	var out: Dictionary = SaveData.migrate({"version": 8})
	assert_eq(out["unlocked_tier"], 0)
	assert_eq(out["selected_tier"], 0)
	var odd: Dictionary = SaveData.migrate({"unlocked_tier": 2, "selected_tier": 7})
	assert_eq(odd["selected_tier"], 2, "고른 단계는 열린 단계를 넘지 못함")


func test_weapon_select_and_scales() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_eq(run.weapons.size(), 6)
	var sword: WeaponData = run.weapons[0]
	var staff: WeaponData = run.weapons[1]
	assert_eq(WeaponSelect.pick(run.weapons, "staff", []), sword, "안 샀으면 기본 무기")
	assert_eq(WeaponSelect.pick(run.weapons, "staff", ["staff"]), staff)
	assert_eq(WeaponSelect.pick(run.weapons, "zzz", ["staff"]), sword, "모르는 id")
	assert_false(WeaponSelect.can_unlock(100, staff, []), "재화 모자람")
	assert_true(WeaponSelect.can_unlock(staff.unlock_cost, staff, []))
	assert_eq(staff.basic_attack.range_type, SkillData.RangeType.RANGED)


func test_migrate_weapons() -> void:
	var out: Dictionary = SaveData.migrate({"version": 9})
	assert_eq(out["unlocked_weapons"], [])
	assert_eq(out["selected_weapon"], "")
	assert_eq(SaveData.migrate({"unlocked_weapons": ["a", 3, "a"], "selected_weapon": 5})["unlocked_weapons"], ["a"])


func test_wave_schedule_extra_ratio() -> void:
	var enemy: EnemyData = EnemyData.new()
	var entry: WaveEntry = WaveEntry.new()
	entry.enemy = enemy
	entry.count = 10
	var wave: WaveData = WaveData.new()
	wave.entries = [entry] as Array[WaveEntry]
	assert_eq(WaveSchedule.build(wave).size(), 10)
	assert_eq(WaveSchedule.build(wave, 0.4).size(), 14)
	assert_eq(WaveSchedule.build(wave, -1.0).size(), 10, "음수는 무시")
	wave.is_boss_wave = true
	assert_eq(WaveSchedule.build(wave, 0.4).size(), 10, "보스 웨이브는 그대로")


func test_default_tiers_add_enemies() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_eq(run.difficulties[0].extra_enemy_ratio, 0.0)
	assert_gt(run.difficulties[4].extra_enemy_ratio, run.difficulties[1].extra_enemy_ratio)


func test_boss_pick_follows_chance() -> void:
	var main: EnemyData = EnemyData.new()
	var alt: EnemyData = EnemyData.new()
	var alts: Array[EnemyData] = [alt]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	assert_eq(BossPick.pick(main, alts, 0.0, rng), main, "확률 0이면 기본 보스")
	assert_eq(BossPick.pick(main, alts, 1.0, rng), alt, "확률 1이면 다른 보스")
	assert_eq(BossPick.pick(main, [] as Array[EnemyData], 1.0, rng), main, "후보 없으면 기본")


func test_default_boss_alternatives() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var last: WaveData = run.waves[run.waves.size() - 1]
	assert_eq(last.boss_alternatives.size(), 1)
	assert_true(last.boss_alternatives[0].is_boss)
	assert_gt(run.difficulties[4].alt_boss_chance, run.difficulties[0].alt_boss_chance)


func test_bow_weapon_data() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var bow: WeaponData = run.weapons[2]
	assert_eq(bow.id, &"bow")
	assert_eq(bow.basic_attack.range_type, SkillData.RangeType.RANGED)
	assert_gt(bow.basic_attack.pierce_count, 0)
	assert_false(bow.blade_polygon.is_empty())


func test_rune_fusion_tiers() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_eq(run.rune_fusions.size(), 13)
	var results: Dictionary = {}
	for r in run.rune_fusions:
		results[String(r.result.id)] = r
		assert_false(r.result.effects.is_empty(), "합성 룬은 효과가 있다")
	for id in ["magma", "storm", "mud", "volcano", "permafrost"]:
		assert_true(results.has(id), id)
	var volcano: RuneRecipe = results["volcano"]
	assert_eq([String(volcano.a.id), String(volcano.b.id)], ["magma", "storm"], "합성 룬끼리 다시 합성")
	assert_lt(volcano.success_rate, results["magma"].success_rate, "위 단계일수록 어렵다")
	assert_gt(volcano.cost, results["magma"].cost)


func test_weapon_price_by_purchase_order() -> void:
	var w: WeaponData = WeaponData.new()
	w.unlock_cost = 300
	var costs: PackedInt32Array = PackedInt32Array([500, 1000])
	assert_eq(WeaponSelect.price(w, [], costs), 500, "첫 구매")
	assert_eq(WeaponSelect.price(w, ["bow"], costs), 1000, "두 번째 구매")
	assert_eq(WeaponSelect.price(w, ["bow", "staff"], costs), 1000, "넘치면 마지막 값")
	assert_eq(WeaponSelect.price(w, [], PackedInt32Array()), 300, "값 목록이 없으면 무기 자신의 값")
	assert_false(WeaponSelect.can_unlock(499, w, [], costs))
	assert_true(WeaponSelect.can_unlock(500, w, [], costs))


func test_poison_rune_fusions() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var by_result: Dictionary = {}
	for r in run.rune_fusions:
		by_result[String(r.result.id)] = r
	for pair in [["smog", "fire", &"burn"], ["swamp", "water", &"chill"], ["acid", "lightning", &"shock"]]:
		assert_true(by_result.has(pair[0]), pair[0])
		var r: RuneRecipe = by_result[pair[0]]
		assert_eq([String(r.a.id), String(r.b.id)], ["poison", pair[1]], "독 + 재료")
		assert_true(r.result.fused)
		assert_eq(r.result.effects.size(), 2, "독 + 상대 효과")
		assert_eq(r.result.effects[0].kind, StatusEffect.Kind.POISON)


func test_earth_wind_rune_fusions() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var by_result: Dictionary = {}
	for r in run.rune_fusions:
		by_result[String(r.result.id)] = r
	for trio in [["blight", "poison", "earth"], ["miasma", "poison", "wind"], ["sandstorm", "earth", "wind"]]:
		assert_true(by_result.has(trio[0]), trio[0])
		var r: RuneRecipe = by_result[trio[0]]
		assert_eq([String(r.a.id), String(r.b.id)], [trio[1], trio[2]])
		assert_true(r.result.fused)
	assert_gt(by_result["miasma"].result.knockback_add, 0.0, "바람이 섞이면 밀치기")
