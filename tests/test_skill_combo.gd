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
	table.rules = [_rule(&"베기", &"찌르기", 1.5), _rule(&"찌르기", &"베기", 0.7), _rule(&"얼음", &"불", 2.0)]
	table.affinity_rules = [_rule(&"물", &"불", 1.5), _rule(&"불", &"물", 0.7)]


func test_no_previous_skill_is_one() -> void:
	assert_eq(SkillCombo.sequence_multiplier([], [&"찌르기"], 0.0, table), 1.0)

func test_slash_then_thrust_bonus() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"베기"], [&"찌르기"], 1.0, table), 1.5)

func test_thrust_then_slash_penalty() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"찌르기"], [&"베기"], 1.0, table), 0.7)

func test_expired_chain_is_one() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"베기"], [&"찌르기"], 3.01, table), 1.0)
	assert_eq(SkillCombo.sequence_multiplier([&"베기"], [&"찌르기"], 3.0, table), 1.5)

func test_multi_tag_skill_matches() -> void:
	# 불 베기(베기 + 불) → 찌르기
	assert_eq(SkillCombo.sequence_multiplier([&"베기", &"불"], [&"찌르기"], 1.0, table), 1.5)

func test_multiple_rules_multiply() -> void:
	# 얼음 베기 → 불 찌르기: 베기→찌르기 1.5 × 얼음→불 2.0
	assert_almost_eq(SkillCombo.sequence_multiplier([&"베기", &"얼음"], [&"찌르기", &"불"], 1.0, table), 3.0, 0.0001)

func test_same_skill_no_rule_is_one() -> void:
	assert_eq(SkillCombo.sequence_multiplier([&"베기"], [&"베기"], 1.0, table), 1.0)

func test_final_multiplier_clamps() -> void:
	assert_eq(SkillCombo.final_multiplier(4.0, 1.0, table), 3.0)
	assert_eq(SkillCombo.final_multiplier(0.7, 0.5, table), 0.5)
	assert_almost_eq(SkillCombo.final_multiplier(1.5, 1.0, table), 1.5, 0.0001)

func test_affinity_strong() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"물"], &"불", table), 1.5)

func test_affinity_weak() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"불"], &"물", table), 0.7)

func test_affinity_same_element_is_one() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"불"], &"불", table), 1.0)

func test_affinity_neutral_enemy_is_one() -> void:
	assert_eq(SkillCombo.affinity_multiplier([&"불"], &"", table), 1.0)

func test_affinity_multi_tag_skill() -> void:
	# 불 베기(베기 + 불) → 물 적
	assert_eq(SkillCombo.affinity_multiplier([&"베기", &"불"], &"물", table), 0.7)

func test_sequence_times_affinity_clamped() -> void:
	# 베기→찌르기 1.5 × 물→불 1.5 = 2.25 (범위 안)
	assert_almost_eq(SkillCombo.final_multiplier(1.5, 1.5, table), 2.25, 0.0001)
	# 찌르기→베기 0.7 × 불→물 0.7 = 0.49 → 0.5로 자름
	assert_eq(SkillCombo.final_multiplier(0.7, 0.7, table), 0.5)


func test_wildcard_to_tag() -> void:
	table.rules.append(_rule(&"막힘", &"*", 2.0))
	assert_eq(SkillCombo.situation_multiplier([&"막힘"], [&"찌르기"], table), 2.0)
	assert_eq(SkillCombo.situation_multiplier([&"막힘"], [&"아무거나"], table), 2.0)


func test_situation_ignores_time_and_empty() -> void:
	table.rules.append(_rule(&"예고중", &"찌르기", 1.5))
	assert_eq(SkillCombo.situation_multiplier([&"예고중"], [&"찌르기"], table), 1.5)
	assert_eq(SkillCombo.situation_multiplier([], [&"찌르기"], table), 1.0)
	assert_eq(SkillCombo.situation_multiplier([&"예고중"], [&"베기"], table), 1.0)


func test_sequence_situation_affinity_product_clamped() -> void:
	table.rules.append(_rule(&"막힘", &"*", 2.0))
	var seq: float = SkillCombo.sequence_multiplier([&"베기"], [&"찌르기"], 1.0, table)
	var sit: float = SkillCombo.situation_multiplier([&"막힘"], [&"찌르기"], table)
	assert_eq(SkillCombo.final_multiplier(seq * sit, 1.5, table), 3.0, "1.5 × 2 × 1.5 = 4.5 → 3.0")


func test_air_combo_rules_in_data() -> void:
	var data: ComboTable = load("res://data/skills/combo_table.tres")
	var air: Array[StringName] = [&"공중"]
	assert_almost_eq(SkillCombo.situation_multiplier(air, [&"베기"] as Array[StringName], data), 1.3, 0.001, "공중 → 아무 스킬 ×1.3")
	assert_almost_eq(SkillCombo.situation_multiplier(air, [&"도약"] as Array[StringName], data), 1.3 * 1.5, 0.001, "공중 → 도약 베기는 ×1.5가 더 붙음")
