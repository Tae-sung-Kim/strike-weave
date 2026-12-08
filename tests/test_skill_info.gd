extends GutTest


func test_null_skill_gives_empty_text() -> void:
	assert_eq(SkillInfo.text(null), "")


func test_text_has_name_kind_and_cooldown() -> void:
	var skill: SkillData = load("res://data/skills/throwing_dagger.tres")
	var text: String = SkillInfo.text(skill)
	assert_true(text.contains(skill.title()))
	assert_eq(text.split("\n").size(), 3, "이름, 종류·태그, 수치")
	var with_rune: String = SkillInfo.text(skill, load("res://data/elements/fire.tres"))
	assert_eq(with_rune.split("\n").size(), 4, "룬이 있으면 한 줄 더")
