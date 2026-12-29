extends GutTest
# 스킬 칸 이름: 어떤 스킬·룬 조합도 두 언어 모두 칸 안에 두 줄 이하로 들어온다.


func test_every_skill_name_fits_two_lines() -> void:
	var locale: String = TranslationServer.get_locale()
	var run: RunData = load("res://data/waves/run_default.tres")
	var screen: EquipScreen = (load("res://scenes/ui/equip_screen.tscn") as PackedScene).instantiate()
	add_child_autofree(screen)
	var font: Font = screen.get_node("Root").get_theme_font("font", "Button")
	var width: float = screen.slot_size.x - EquipScreen.Rows.SLOT_PADDING
	var bad: Array[String] = []
	for lang in ["ko", "en"]:
		TranslationServer.set_locale(lang)
		for skill: SkillData in run.start_skills + run.skill_pool + run.trophy_skills + run.element_skills:
			for rune: ElementData in LoadoutSetup.all_runes(run):
				var text: String = TextWrap.wrap_words("Q  " + skill.with_element(rune).title(), font, EquipScreen.Rows.LONG_NAME_FONT, width)
				if text.count("\n") > 1 or font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, EquipScreen.Rows.LONG_NAME_FONT).x > width:
					bad.append(text)
	TranslationServer.set_locale(locale)
	assert_eq(bad, [] as Array[String])
