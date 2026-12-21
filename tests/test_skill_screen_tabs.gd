extends GutTest
# 스킬 창 왼쪽 탭 분류: 조합 결과는(합성 무기 전용이어도) 조합 탭, 합성 무기 고유 스킬은 전용 탭, 나머지는 기본 탭.


func test_every_fusion_result_goes_to_fused_tab() -> void:
	var s: SkillScreen = (load("res://scenes/ui/skill_screen.tscn") as PackedScene).instantiate() as SkillScreen
	add_child_autofree(s)
	for recipe in s.run.fusions:
		assert_eq(s._tab_of(recipe.result), 1, "%s는 조합 탭" % recipe.result.id)
	var exclusive_seen: bool = false
	for skill in s.run.skill_pool:
		if skill.is_exclusive():
			exclusive_seen = true
			assert_eq(s._tab_of(skill), 2, "%s는 전용 탭" % skill.id)
		else:
			assert_eq(s._tab_of(skill), 0, "%s는 기본 탭" % skill.id)
	assert_true(exclusive_seen, "합성 무기 고유 스킬이 있다")
