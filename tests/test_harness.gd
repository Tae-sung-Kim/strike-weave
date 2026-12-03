extends GutTest
# 하네스 자체 확인: autoload 등록과 Resource 기본값. 실제 로직 테스트가 생기면 이 파일은 지워도 된다.

func test_autoloads_registered() -> void:
	assert_not_null(Events, "Events autoload")
	assert_not_null(RunManager, "RunManager autoload")
	assert_not_null(SaveManager, "SaveManager autoload")

func test_skill_data_defaults() -> void:
	var s: SkillData = SkillData.new()
	assert_eq(s.range_type, SkillData.RangeType.MELEE)
	assert_eq(s.damage_multiplier, 1.0)
