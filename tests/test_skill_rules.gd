extends GutTest
# 데이터 규칙: data/skills의 원거리 스킬은 투사체 씬이 있고 날아가는 시간(사거리 ÷ 속도)이 1초 이하(GDD).

const DIR: String = "res://data/skills/"


func _ranged_skills() -> Array[SkillData]:
	var out: Array[SkillData] = []
	for file in DirAccess.get_files_at(DIR):
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var res: Resource = load(DIR + file.trim_suffix(".remap"))
		var skill: SkillData = res as SkillData
		if skill != null and skill.range_type == SkillData.RangeType.RANGED:
			out.append(skill)
	return out


func test_has_ranged_skills() -> void:
	assert_gt(_ranged_skills().size(), 0)


func test_ranged_flight_time_and_scene() -> void:
	for s in _ranged_skills():
		assert_not_null(s.projectile_scene, "%s 투사체 씬" % s.id)
		assert_gt(s.projectile_speed, 0.0, "%s 속도" % s.id)
		assert_lte(s.projectile_range / s.projectile_speed, 1.0, "%s 날아가는 시간 ≤ 1초" % s.id)


func test_slam_then_thrust_rule() -> void:
	var table: ComboTable = load(DIR + "combo_table.tres")
	var strong: Array[StringName] = [&"smash"]
	var thrust: Array[StringName] = [&"thrust"]
	assert_almost_eq(SkillCombo.sequence_multiplier(strong, thrust, 0.0, table), 1.4, 0.0001, "강타 → 찌르기")
