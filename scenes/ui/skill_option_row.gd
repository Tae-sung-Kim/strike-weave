class_name SkillOptionRow
extends RefCounted
# 책임: 스킬 창 강화 탭의 옵션 칸 한 줄을 만든다. 스킬이 가진 옵션 중 하나를 고르고(저장), 강화 단계가 모자라면 잠금 글자만 보인다.
# 옵션 적용은 SkillUpgrade.leveled()가 한다. 글자는 번역 키.

const LOCKED_COLOR: Color = Color(0.5, 0.5, 0.56)
const TITLE_COLOR: Color = Color(0.7, 0.75, 0.85)


## 옵션이 없는 스킬이면 null. on_changed는 고른 뒤(저장 끝) 부른다.
static func build(skill: SkillData, level: int, run: RunData, on_changed: Callable) -> Control:
	var options: Array[SkillOption] = []
	for o in skill.options:
		if o != null:
			options.append(o)
	if options.is_empty():
		return null
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var title: Label = Label.new()
	title.text = TranslationServer.translate("SKILL_OPTION_TITLE")
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.custom_minimum_size.x = 90.0
	row.add_child(title)
	if level < run.option_unlock_level:
		var locked: Label = Label.new()
		locked.text = TranslationServer.translate("SKILL_OPTION_LOCKED") % run.option_unlock_level
		locked.add_theme_color_override("font_color", LOCKED_COLOR)
		row.add_child(locked)
		return row
	var pick: OptionButton = OptionButton.new()
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.add_item(TranslationServer.translate("SKILL_OPTION_NONE"))
	var current: StringName = SaveManager.get_skill_option(skill)
	for i in options.size():
		pick.add_item("%s: %s" % [TranslationServer.translate(options[i].display_name), TranslationServer.translate(options[i].description)])
		if options[i].id == current:
			pick.select(i + 1)
	pick.item_selected.connect(func(index: int) -> void:
		SaveManager.set_skill_option(skill, &"" if index == 0 else options[index - 1].id)
		SaveManager.save()
		on_changed.call())
	row.add_child(pick)
	return row
