extends GutTest
# 약한 단계 반복 방지: 무기 강화 구간에 따른 드랍 배율, 단계별 장신구 수치 상한(2026-12-28 사용자).

const RUN: RunData = preload("res://data/waves/run_default.tres")
const LEVELS: PackedInt32Array = [3, 5, 8, 10, 12, 15, 18, 20]


func test_scale_changes_only_at_bonus_levels() -> void:
	for level in 10:
		assert_eq(Loot.stage_scale(level, LEVELS, 10, RUN), 1.0, "10단계는 9강까지 그대로 %d" % level)
	for level in [10, 11]:
		assert_eq(Loot.stage_scale(level, LEVELS, 10, RUN), RUN.loot_low_scale)
	for level in [12, 13, 15]:
		assert_eq(Loot.stage_scale(level, LEVELS, 10, RUN), 0.0, "10단계 반복은 안 나온다 %d강" % level)
	# [강화, 온전히 나오는 최저 단계, 줄어서 나오는 최저 단계]
	for row in [[5, 6, 3], [8, 10, 6], [10, 15, 10], [12, 22, 15], [15, 30, 22], [18, 40, 30], [20, 50, 40]]:
		assert_eq(Loot.stage_scale(row[0], LEVELS, row[1], RUN), 1.0, "%d강 온전" % row[0])
		assert_eq(Loot.stage_scale(row[0], LEVELS, row[1] - 1, RUN), RUN.loot_low_scale, "%d강 감소" % row[0])
		assert_eq(Loot.stage_scale(row[0], LEVELS, row[2], RUN), RUN.loot_low_scale, "강화 직전에 온전하던 단계는 0이 되지 않는다")
		assert_eq(Loot.stage_scale(row[0], LEVELS, row[2] - 1, RUN), 0.0, "%d강 없음" % row[0])
	assert_eq(Loot.stage_scale(0, LEVELS, 1, RUN), 1.0)


func test_every_weapon_uses_the_same_bonus_levels() -> void:
	for w in RUN.weapons:
		assert_eq(w.bonus_levels, LEVELS, String(w.id))
	assert_eq(RUN.loot_full_stages.size(), LEVELS.size())
	assert_eq(RUN.accessory_caps.size(), RUN.accessory_cap_stages.size())


func test_accessory_stats_are_capped_by_stage() -> void:
	assert_eq(Loot.accessory_cap(20, RUN), RUN.accessory_caps[0])
	assert_eq(Loot.accessory_cap(21, RUN), RUN.accessory_caps[1])
	assert_eq(Loot.accessory_cap(41, RUN), 1.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var def: AccessoryData = RUN.accessories[0].duplicate()
	def.roll_cap = 0.4
	for i in 200:
		var item: Dictionary = AccessoryItems.roll(def, AccessoryBonus.RULES, rng, false)
		assert_lte(item["roll"], 0.4)
		for o in item["opts"]:
			assert_lte(o["roll"], 0.4)


func test_boss_drops_follow_scale_and_cap() -> void:
	var data: Dictionary = SaveManager.data
	SaveManager.data = SaveData.defaults()
	var got: Array[Resource] = []
	var add: Callable = func(item: Resource, _at: Vector2) -> void: got.append(item)
	Events.loot_dropped.connect(add)
	var boss: EnemyData = load("res://data/enemies/boss.tres")
	var mode: GameMode = load("res://data/modes/stage.tres")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 300:
		RunLoot.roll(boss, Vector2.ZERO, mode, RunManager.tier(), 0, null, RUN, RUN.skill_pool, RUN.drop_runes, rng, 0.0, 0.4)
	assert_eq(got.size(), 0, "배율 0이면 장신구도 조각도 안 나온다")
	assert_eq(SaveManager.tx.fail_streak(RunLoot.ELEMENT_SHARD_KEY), 0, "실패 보정도 안 쌓인다")
	for i in 300:
		RunLoot.roll(boss, Vector2.ZERO, mode, RunManager.tier(), 0, null, RUN, RUN.skill_pool, RUN.drop_runes, rng, 1.0, 0.4)
	Events.loot_dropped.disconnect(add)
	var accs: Array = got.filter(func(r: Resource) -> bool: return r is AccessoryData)
	assert_gt(accs.size(), 0)
	for a: AccessoryData in accs:
		assert_eq(a.roll_cap, 0.4)
	for a in RUN.accessories:
		assert_eq(a.roll_cap, 1.0, "원본은 그대로")
	var counts: Array[Dictionary] = StageClearScreen.item_counts([accs[0], accs[0].duplicate()])
	assert_eq(counts.size(), 1, "같은 장신구는 한 줄로 묶인다")
	SaveManager.data = data
