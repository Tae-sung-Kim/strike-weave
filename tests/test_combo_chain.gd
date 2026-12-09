extends GutTest


func _table() -> ComboTable:
	var t: ComboTable = ComboTable.new()
	t.chain_time = 3.0
	t.boost_from_chain = 3
	t.boost_max_level = 2
	return t


func _tags(id: StringName) -> Array[StringName]:
	return [id] as Array[StringName]


func test_boost_starts_at_third_chain() -> void:
	var c: ComboChain = ComboChain.new()
	var t: ComboTable = _table()
	assert_eq(c.register(_tags(&"a"), 0.0, t), 0)
	assert_eq(c.register(_tags(&"b"), 1.0, t), 0)
	assert_eq(c.register(_tags(&"c"), 2.0, t), 1, "세 번째부터 1단계")
	assert_eq(c.register(_tags(&"d"), 3.0, t), 2, "네 번째 2단계")
	assert_eq(c.register(_tags(&"e"), 4.0, t), 2, "최대에서 멈춤")


func test_slow_gap_resets_chain() -> void:
	var c: ComboChain = ComboChain.new()
	var t: ComboTable = _table()
	c.register(_tags(&"a"), 0.0, t)
	c.register(_tags(&"b"), 1.0, t)
	assert_eq(c.register(_tags(&"c"), 9.0, t), 0, "늦으면 다시 1부터")
	assert_eq(c.chain, 1)


func test_penalty_combo_resets_chain() -> void:
	var c: ComboChain = ComboChain.new()
	var t: ComboTable = _table()
	var rule: ComboRule = ComboRule.new()
	rule.from_tag = &"b"
	rule.to_tag = &"c"
	rule.multiplier = 0.7
	t.rules = [rule] as Array[ComboRule]
	c.register(_tags(&"a"), 0.0, t)
	c.register(_tags(&"b"), 1.0, t)
	assert_eq(c.register(_tags(&"c"), 2.0, t), 0, "감소 콤보(b→c ×0.7)는 이어지지 않음")


func test_common_count_and_damage_rule() -> void:
	var t: ComboTable = _table()
	t.boost_counts = PackedInt32Array([2, 3])
	t.boost_damage = PackedFloat32Array([0.9, 0.8])
	assert_eq(ComboChain.count_for(0, t), 1, "강화 아님 = 한 번")
	assert_eq(ComboChain.count_for(1, t), 2)
	assert_eq(ComboChain.count_for(2, t), 3)
	assert_almost_eq(ComboChain.damage_for(1, t), 0.9, 0.0001)
	assert_almost_eq(ComboChain.damage_for(2, t), 0.8, 0.0001)
	assert_almost_eq(ComboChain.damage_for(0, t), 1.0, 0.0001)
	assert_eq(ComboChain.extras(0, 1, t), 1, "공통 규칙: 개수 - 1")
	assert_eq(ComboChain.extras(0, 2, t), 2)
	assert_eq(ComboChain.extras(0, 0, t), 0)


func test_skill_override_and_scaling() -> void:
	var t: ComboTable = _table()
	assert_eq(ComboChain.extras(3, 1, t), 2, "스킬 따로 정함: 1단계 올림")
	assert_eq(ComboChain.extras(3, 2, t), 3)
	assert_almost_eq(ComboChain.scaled(1.2, 1, t), 1.1, 0.0001)
	assert_almost_eq(ComboChain.scaled(0.6, 2, t), 0.6, 0.0001)


func test_which_skills_multiply() -> void:
	var s: SkillData = SkillData.new()
	assert_true(s.multi_allowed(), "베기")
	s.action = SkillData.Action.SPIN
	assert_true(s.multi_allowed())
	s.action = SkillData.Action.RAIN
	assert_true(s.multi_allowed())
	for a in [SkillData.Action.BLOCK, SkillData.Action.LEAP, SkillData.Action.SLAM, SkillData.Action.DASH_STRIKE]:
		s.action = a
		assert_false(s.multi_allowed(), "한 번만 나가는 행동")
	s.action = SkillData.Action.STRIKE
	s.combo_multi = false
	assert_false(s.multi_allowed(), "스킬에서 끔")
