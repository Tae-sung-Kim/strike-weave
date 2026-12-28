extends GutTest
# SkillCombo: 순서 콤보 배율과 최종 배율 자르기.

var table: ComboTable


func _rule(from: StringName, to: StringName, m: float) -> ComboRule:
	var r: ComboRule = ComboRule.new()
	r.from_tag = from
	r.to_tag = to
	r.multiplier = m
	return r


func before_each() -> void:
	table = ComboTable.new()
	table.chain_time = 3.0
	table.min_multiplier = 0.5
	table.max_multiplier = 3.0
	table.rules = [_rule(&"slash", &"thrust", 1.5), _rule(&"thrust", &"slash", 0.7), _rule(&"ice", &"fire", 2.0)]
	table.affinity_rules = [_rule(&"water", &"fire", 1.5), _rule(&"fire", &"water", 0.7)]


func test_no_previous_skill_is_one() -> void:
	assert_eq(SkillCombo.sequence_multiplier([], [&"thrust"], 0.0, table), 1.0)

func test_slash_then_thrust_bonus() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"slash"], [&"thrust"], 1.0, table), 1.5)

func test_thrust_then_slash_penalty() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"thrust"], [&"slash"], 1.0, table), 0.7)

func test_expired_chain_is_one() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"slash"], [&"thrust"], 3.01, table), 1.0)
	assert_eq(SkillCombo.sequence_multiplier([&"slash"], [&"thrust"], 3.0, table), 1.5)

func test_multi_tag_skill_matches() -> void:
	# 불 베기(베기 + 불) → 찌르기
	assert_eq(SkillCombo.sequence_multiplier([&"slash", &"fire"], [&"thrust"], 1.0, table), 1.5)

func test_multiple_rules_multiply() -> void:
	# 얼음 베기 → 불 찌르기: 베기→찌르기 1.5 × 얼음→불 2.0
	assert_almost_eq(SkillCombo.sequence_multiplier([&"slash", &"ice"], [&"thrust", &"fire"], 1.0, table), 3.0, 0.0001)

func test_same_skill_no_rule_is_one() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"slash"], [&"slash"], 1.0, table), 1.0)

func test_final_multiplier_clamps() -> void:
	assert_eq(SkillCombo.final_multiplier(4.0, 1.0, table), 3.0)
	assert_eq(SkillCombo.final_multiplier(0.7, 0.5, table), 0.5)
	assert_almost_eq(SkillCombo.final_multiplier(1.5, 1.0, table), 1.5, 0.0001)

func test_affinity_strong() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"water"], &"fire", table), 1.5)

func test_affinity_weak() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"fire"], &"water", table), 0.7)

func test_affinity_same_element_is_one() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"fire"], &"fire", table), 1.0)

func test_affinity_neutral_enemy_is_one() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"fire"], &"", table), 1.0)

func test_affinity_multi_tag_skill() -> void:
	# 불 베기(베기 + 불) → 물 적
	assert_eq(SkillCombo.affinity_multiplier([&"slash", &"fire"], &"water", table), 0.7)

func test_sequence_times_affinity_clamped() -> void:
	# 베기→찌르기 1.5 × 물→불 1.5 = 2.25 (범위 안)
	assert_almost_eq(SkillCombo.final_multiplier(1.5, 1.5, table), 2.25, 0.0001)
	# 찌르기→베기 0.7 × 불→물 0.7 = 0.49 → 0.5로 자름
	assert_eq(SkillCombo.final_multiplier(0.7, 0.7, table), 0.5)


func test_wildcard_to_tag() -> void:
	table.rules.append(_rule(&"blocked", &"*", 2.0))
	assert_eq(SkillCombo.situation_multiplier([&"blocked"], [&"thrust"], table), 2.0)
	assert_eq(SkillCombo.situation_multiplier([&"blocked"], [&"any"], table), 2.0)


func test_situation_ignores_time_and_empty() -> void:
	table.rules.append(_rule(&"windup", &"thrust", 1.5))
	assert_eq(SkillCombo.situation_multiplier([&"windup"], [&"thrust"], table), 1.5)
	assert_eq(SkillCombo.situation_multiplier([], [&"thrust"], table), 1.0)
	assert_eq(SkillCombo.situation_multiplier([&"windup"], [&"slash"], table), 1.0)


func test_sequence_situation_affinity_product_clamped() -> void:
	table.rules.append(_rule(&"blocked", &"*", 2.0))
	var seq: float = SkillCombo.sequence_multiplier([&"slash"], [&"thrust"], 1.0, table)
	var sit: float = SkillCombo.situation_multiplier([&"blocked"], [&"thrust"], table)
	assert_eq(SkillCombo.final_multiplier(seq * sit, 1.5, table), 3.0, "1.5 × 2 × 1.5 = 4.5 → 3.0")


func test_air_combo_rules_in_data() -> void:
	var data: ComboTable = load("res://data/skills/combo_table.tres")
	var air: Array[StringName] = [&"airborne"]
	assert_almost_eq(SkillCombo.situation_multiplier(air, [&"slash"] as Array[StringName], data), 1.3, 0.001, "공중 → 아무 스킬 ×1.3")
	assert_almost_eq(SkillCombo.situation_multiplier(air, [&"leap"] as Array[StringName], data), 1.3 * 1.5, 0.001, "공중 → 도약 베기는 ×1.5가 더 붙음")


func _skill(id: String, rune: String = "") -> SkillData:
	var skill: SkillData = load("res://data/skills/%s.tres" % id)
	return skill if rune == "" else skill.with_element(load("res://data/elements/%s.tres" % rune))


func test_pair_counts_order_rune_element_and_reaction() -> void:
	var data: ComboTable = load("res://data/skills/combo_table.tres")
	var up: Dictionary = SkillCombo.pair(_skill("slash"), _skill("thrust"), data)
	var down: Dictionary = SkillCombo.pair(_skill("thrust"), _skill("slash"), data)
	assert_gt(up["multiplier"], 1.0, "베기 → 찌르기는 오름")
	assert_lt(down["multiplier"], 1.0, "찌르기 → 베기는 내려감")
	assert_eq(up["reactions"].size(), 0, "룬이 없으면 반응 없음")
	var melt: Dictionary = SkillCombo.pair(_skill("slash", "ice"), _skill("thrust", "fire"), data)
	assert_true(melt["reactions"].any(func(r: ReactionRule) -> bool: return r.display_name == "REACTION_MELT"), "얼음 룬 → 불 룬은 융해")
	assert_gt(melt["multiplier"], up["multiplier"])
	assert_lte(melt["multiplier"], data.max_multiplier, "전투와 같은 상한")
