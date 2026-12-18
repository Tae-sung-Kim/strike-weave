extends GutTest
# 보스 전리품 스킬: 재화로 못 사고, 보스 러시 조각 5개를 모으면 해금. 단계 모드 드롭 풀에는 없다.

const RUN: RunData = preload("res://data/waves/run_default.tres")

var _saved: Dictionary


func before_each() -> void:
	_saved = SaveManager.data.duplicate(true)
	SaveManager.data = SaveData.defaults()


func after_each() -> void:
	SaveManager.data = _saved


func test_two_trophy_skills_for_every_weapon() -> void:
	assert_eq(RUN.trophy_skills.size(), 2)
	for s in RUN.trophy_skills:
		assert_true(s.is_trophy())
		assert_eq(s.weapon_types.size(), 0, "모든 무기 공용")
		assert_true(s.name_text().begins_with(SkillData.TROPHY_MARK))
		assert_false(RUN.skill_pool.has(s), "단계 모드 드롭 풀에 없다")


func test_cannot_buy_with_currency() -> void:
	var s: SkillData = RUN.trophy_skills[0]
	assert_false(SkillUnlock.is_unlocked(s, []))
	assert_false(SkillUnlock.can_unlock(999999, s, []))


func test_unlocks_after_enough_shards_and_spends_them() -> void:
	var s: SkillData = RUN.trophy_skills[0]
	var drops: Array = []
	for i in s.trophy_shards - 1:
		drops.append(s)
	SaveManager.add_drops(drops)
	assert_false(SaveManager.unlocked_skill_ids().has(String(s.id)))
	assert_eq(SaveManager.stash_count("shards", s.id), s.trophy_shards - 1)
	SaveManager.add_drops([s])
	assert_true(SaveManager.unlocked_skill_ids().has(String(s.id)))
	assert_eq(SaveManager.stash_count("shards", s.id), 0)
	# 해금 뒤 조각은 강화용으로 쌓인다.
	SaveManager.add_drops([s])
	assert_eq(SaveManager.stash_count("shards", s.id), 1)


func test_unlocked_trophy_skill_is_equippable() -> void:
	var s: SkillData = RUN.trophy_skills[1]
	assert_true(LoadoutSetup.all_skills(RUN).has(s))
	assert_false(SkillUnlock.available(LoadoutSetup.all_skills(RUN), []).has(s))
	assert_true(SkillUnlock.available(LoadoutSetup.all_skills(RUN), [String(s.id)]).has(s))


func test_shard_chance_rises_and_caps() -> void:
	var rush: GameMode = load("res://data/modes/boss_rush.tres")
	assert_almost_eq(rush.shard_run_chance(0), 0.03, 0.00001)
	assert_almost_eq(rush.shard_run_chance(1), 0.05, 0.00001)
	assert_almost_eq(rush.shard_run_chance(30), 0.15, 0.00001)
	assert_eq(load("res://data/modes/stage.tres").shard_run_chance(4), 0.0)
