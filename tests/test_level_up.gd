extends GutTest
# LevelUp: 경험치·레벨, 선택지, 적용.

var run: RunData
var slash: SkillData
var thrust: SkillData
var rng: RandomNumberGenerator


func _skill(id: StringName) -> SkillData:
	var s: SkillData = SkillData.new()
	s.id = id
	s.display_name = String(id)
	s.damage_multiplier = 1.5
	s.cooldown = 2.0
	return s


func before_each() -> void:
	run = RunData.new()
	slash = _skill(&"slash")
	thrust = _skill(&"thrust")
	run.skill_pool = [slash, thrust]
	rng = RandomNumberGenerator.new()
	rng.seed = 1


func _slots(list: Array) -> Array[SkillData]:
	var s: Array[SkillData] = []
	s.assign(list)
	return s


func test_xp_curve() -> void:
	assert_eq(LevelUp.xp_to_next(1, run), 4)
	assert_eq(LevelUp.xp_to_next(3, run), 8)


func test_add_xp_multi_level() -> void:
	# 4 + 6 = 10 → 레벨 3, 남는 1
	assert_eq(LevelUp.add_xp(1, 0, 11, run), [3, 1, 2])
	assert_eq(LevelUp.add_xp(1, 2, 1, run), [1, 3, 0])


func test_choices_unique_and_limited() -> void:
	var choices: Array = LevelUp.make_choices(_slots([slash.duplicate(), null]), {}, run, rng, run.skill_pool)
	assert_eq(choices.size(), 3)
	var keys: Dictionary = {}
	for c in choices:
		keys["%d_%s" % [c.kind, c.skill.id]] = true
	assert_eq(keys.size(), 3, "중복 없음")


func test_owned_skill_not_offered_as_new() -> void:
	run.choice_count = 10
	for c in LevelUp.make_choices(_slots([slash.duplicate(), null]), {}, run, rng, run.skill_pool):
		if c.kind == LevelUp.Kind.NEW_SKILL:
			assert_eq(c.skill.id, &"thrust")


func test_new_skill_offered_even_when_full() -> void:
	run.choice_count = 10
	var slots: Array[SkillData] = _slots([slash.duplicate()])
	var news: Array = LevelUp.make_choices(slots, {}, run, rng, run.skill_pool).filter(func(c: LevelUp.Choice) -> bool: return c.kind == LevelUp.Kind.NEW_SKILL)
	assert_eq(news.size(), 1)
	assert_true(LevelUp.needs_slot(news[0], slots))
	assert_false(LevelUp.needs_slot(news[0], _slots([slash.duplicate(), null])))


func test_max_upgrades_stops_offers() -> void:
	run.skill_pool = [slash]
	var choices: Array = LevelUp.make_choices(_slots([slash.duplicate()]), {&"slash": 3}, run, rng, run.skill_pool)
	assert_eq(choices.size(), 0)


func test_apply_new_skill_copies() -> void:
	var slots: Array[SkillData] = _slots([slash.duplicate(), null, null])
	LevelUp.apply(LevelUp.Choice.new(LevelUp.Kind.NEW_SKILL, thrust), slots, {}, run)
	assert_eq(slots[1].id, &"thrust")
	assert_ne(slots[1], thrust, "원본이 아니라 복사본")


func test_apply_upgrades_copy_not_original() -> void:
	var copy: SkillData = slash.duplicate()
	var ups: Dictionary = {}
	LevelUp.apply(LevelUp.Choice.new(LevelUp.Kind.DAMAGE, copy), _slots([copy]), ups, run)
	LevelUp.apply(LevelUp.Choice.new(LevelUp.Kind.COOLDOWN, copy), _slots([copy]), ups, run)
	assert_almost_eq(copy.damage_multiplier, 1.8, 0.001)
	assert_almost_eq(copy.cooldown, 1.8, 0.001)
	assert_eq(ups[&"slash"], 2)
	assert_eq(slash.damage_multiplier, 1.5, "원본 그대로")


func test_no_damage_upgrade_for_zero_damage_skill() -> void:
	var guard: SkillData = _skill(&"guard")
	guard.damage_multiplier = 0.0
	run.choice_count = 10
	var kinds: Array = LevelUp.make_choices(_slots([guard]), {}, run, rng, run.skill_pool).map(func(c: LevelUp.Choice) -> int: return c.kind)
	assert_false(kinds.has(LevelUp.Kind.DAMAGE), "대미지 강화 없음")
	assert_true(kinds.has(LevelUp.Kind.COOLDOWN))


func test_replace_slot_clears_upgrades() -> void:
	var copy: SkillData = slash.duplicate()
	var slots: Array[SkillData] = _slots([copy])
	var ups: Dictionary = {&"slash": 2}
	LevelUp.apply(LevelUp.Choice.new(LevelUp.Kind.NEW_SKILL, thrust), slots, ups, run, 0)
	assert_eq(slots[0].id, &"thrust")
	assert_ne(slots[0], thrust, "복사본")
	assert_false(ups.has(&"slash"), "버린 스킬 강화 기록 삭제")


func test_full_without_slot_does_nothing() -> void:
	var slots: Array[SkillData] = _slots([slash.duplicate()])
	LevelUp.apply(LevelUp.Choice.new(LevelUp.Kind.NEW_SKILL, thrust), slots, {}, run)
	assert_eq(slots[0].id, &"slash")


func test_pool_param_limits_new_skills() -> void:
	run.choice_count = 10
	var pool: Array[SkillData] = [thrust]
	var ids: Array = LevelUp.make_choices(_slots([null]), {}, run, rng, pool).map(func(c: LevelUp.Choice) -> StringName: return c.skill.id)
	assert_eq(ids, [&"thrust"], "풀 밖 스킬(slash)은 안 나옴")


func test_option_cards_apply_once_and_keep_original() -> void:
	var run: RunData = RunData.new()
	var base: SkillData = SkillData.new()
	base.id = &"s"
	base.damage_multiplier = 1.0
	base.area = 10.0
	base.pierce_count = 0
	var opt: SkillOption = SkillOption.new()
	opt.id = &"wide"
	opt.area_bonus = 0.5
	opt.pierce_bonus = 1
	opt.effect = StatusEffect.new()
	base.options = [opt] as Array[SkillOption]
	var copy: SkillData = base.duplicate()
	var slots: Array[SkillData] = [copy]
	var upgrades: Dictionary = {}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var choices: Array[LevelUp.Choice] = LevelUp.make_choices(slots, upgrades, run, rng, [] as Array[SkillData])
	assert_true(choices.any(func(c: LevelUp.Choice) -> bool: return c.kind == LevelUp.Kind.OPTION))
	var card: LevelUp.Choice = LevelUp.Choice.new(LevelUp.Kind.OPTION, copy, opt)
	LevelUp.apply(card, slots, upgrades, run)
	assert_almost_eq(copy.area, 15.0, 0.001)
	assert_eq(copy.pierce_count, 1)
	assert_eq(copy.effects.size(), 1)
	assert_eq(base.effects.size(), 0, "원본 효과 목록은 그대로")
	var again: Array[LevelUp.Choice] = LevelUp.make_choices(slots, upgrades, run, rng, [] as Array[SkillData])
	assert_false(again.any(func(c: LevelUp.Choice) -> bool: return c.kind == LevelUp.Kind.OPTION), "한 번 고른 옵션은 다시 안 나옴")
