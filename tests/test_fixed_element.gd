extends GutTest
# 고유 속성 스킬: 룬 무시, 한 구성에 하나, 조각 + 재화 해금, 보스 조각 드랍.

const RUN: RunData = preload("res://data/waves/run_default.tres")
const STAGE: GameMode = preload("res://data/modes/stage.tres")
const RUSH: GameMode = preload("res://data/modes/boss_rush.tres")
const METEOR: SkillData = preload("res://data/skills/meteor_fire.tres")
const BLIZZARD: SkillData = preload("res://data/skills/blizzard.tres")
const PLAIN: SkillData = preload("res://data/skills/meteor.tres")
const WATER: ElementData = preload("res://data/elements/water.tres")


func _entry(skill: String, rune: String = "") -> Dictionary:
	return {"skill": skill, "rune": rune}


func test_locked_skill_ignores_rune():
	var copy: SkillData = METEOR.with_element(WATER)
	assert_eq(copy.element, METEOR.element)
	assert_eq(METEOR.with_element(null).element, METEOR.element)
	assert_eq(PLAIN.with_element(WATER).element, WATER)


func test_locked_title_has_no_element_prefix():
	assert_false(METEOR.title(false).begins_with(METEOR.element.name_text() + " "))


func test_only_one_locked_skill_resolves():
	var skills: Array[SkillData] = [METEOR, BLIZZARD]
	var ids: Array = ["meteor_fire", "blizzard"]
	var out: Array[SkillData] = LoadoutSetup.resolve([_entry("meteor_fire"), _entry("blizzard")], skills, [], ids, WeaponData.WeaponType.STAFF)
	assert_eq(out[0], METEOR)
	assert_null(out[1])


func test_locked_taken():
	var skills: Array[SkillData] = [METEOR, BLIZZARD, PLAIN]
	var entries: Array = [_entry("meteor_fire"), _entry(""), _entry("meteor")]
	assert_true(LoadoutSetup.locked_taken(entries, 1, BLIZZARD, skills))
	assert_false(LoadoutSetup.locked_taken(entries, 0, BLIZZARD, skills), "같은 칸을 바꾸면 괜찮다")
	assert_false(LoadoutSetup.locked_taken(entries, 1, METEOR, skills), "같은 스킬을 옮기는 건 괜찮다")
	assert_false(LoadoutSetup.locked_taken(entries, 1, PLAIN, skills))


func test_unlock_needs_shards_and_currency():
	assert_true(METEOR.needs_payment())
	assert_false(SkillUnlock.can_unlock(99999, METEOR, [], 0.0, 99.0, METEOR.trophy_shards - 1))
	assert_false(SkillUnlock.can_unlock(METEOR.unlock_cost - 1, METEOR, [], 0.0, 99.0, METEOR.trophy_shards))
	assert_true(SkillUnlock.can_unlock(METEOR.unlock_cost, METEOR, [], 0.0, 99.0, METEOR.trophy_shards))
	assert_false(SkillUnlock.can_unlock(99999, METEOR, ["meteor_fire"], 0.0, 99.0, 9))


func test_element_shard_skips_unlocked_and_full():
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var skills: Array[SkillData] = [METEOR, BLIZZARD]
	for i in 20:
		assert_eq(Loot.element_shard(skills, ["meteor_fire"], {}, 1.0, rng), BLIZZARD)
	assert_null(Loot.element_shard(skills, ["meteor_fire"], {"blizzard": 3}, 1.0, rng))
	assert_null(Loot.element_shard(skills, [], {}, 0.0, rng))


func test_element_skill_data():
	assert_false(RUN.element_skills.is_empty())
	for s in RUN.element_skills:
		assert_true(s.element_locked, String(s.id))
		assert_not_null(s.element, String(s.id))
		assert_true(s.needs_payment(), String(s.id))
		assert_true(LoadoutSetup.all_skills(RUN).has(s), String(s.id))


func test_rush_drops_a_bit_more_than_stage():
	assert_gt(STAGE.element_shard_chance, 0.0)
	assert_gt(RUSH.element_shard_chance, STAGE.element_shard_chance)
	assert_lte(Pity.apply(RUSH.element_shard_chance, RUSH.element_shard_pity_cap), 0.2, "실패 보정을 다 받아도 낮게")


func test_fused_weapons_share_parent_fixed_skills():
	assert_true(METEOR.usable_with(WeaponData.WeaponType.SCEPTER))
	assert_true(preload("res://data/skills/thunder_spin.tres").usable_with(WeaponData.WeaponType.BATTLE_MAGE))
	assert_true(preload("res://data/skills/frost_volley.tres").usable_with(WeaponData.WeaponType.SNIPER))
	for s in [METEOR, preload("res://data/skills/thunder_spin.tres"), preload("res://data/skills/frost_volley.tres")]:
		assert_false(s.is_exclusive(), "부모 무기와 함께 쓰므로 합성 전용 표시가 없다: %s" % s.id)


func test_each_fused_weapon_has_one_own_fixed_skill():
	for t in [WeaponData.WeaponType.BATTLE_MAGE, WeaponData.WeaponType.SNIPER, WeaponData.WeaponType.SCEPTER]:
		var own: Array = RUN.element_skills.filter(func(s: SkillData) -> bool: return s.is_exclusive() and s.usable_with(t))
		assert_eq(own.size(), 1, "합성 무기마다 전용 고유 속성 스킬 하나: %d" % t)


func test_every_weapon_has_max_achievement():
	var list: AchievementList = preload("res://data/achievements/achievements.tres")
	var stats: Array = []
	for a in list.items:
		stats.append(String(a.stat))
	assert_has(stats, AchievementRules.WEAPONS_MAXED)
	for w in RUN.weapons:
		assert_has(stats, AchievementRules.weapon_max_key(w.id), String(w.id))
