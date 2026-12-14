class_name SkillOptionRow
extends RefCounted
# 책임: 스킬 창 강화 탭의 옵션 칸들을 만든다. 칸은 RunData.option_unlock_levels만큼(지금 4강·8강에 하나씩) 있고, 칸마다 스킬이 가진 옵션 중 하나를 고른다(저장). 같은 옵션을 두 칸에 못 쓴다. 강화 단계가 모자라면 잠금 글자만 보인다.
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
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var slots: int = run.option_unlock_levels.size()
	for slot in slots:
		column.add_child(_slot_row(skill, level, run, options, slot, slots, on_changed))
	return column


static func _slot_row(skill: SkillData, level: int, run: RunData, options: Array[SkillOption], slot: int, slots: int, on_changed: Callable) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var title: Label = Label.new()
	title.text = TranslationServer.translate("SKILL_OPTION_TITLE") + (" %d" % (slot + 1) if slots > 1 else "")
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.custom_minimum_size.x = 90.0
	row.add_child(title)
	if level < run.option_unlock_levels[slot]:
		var locked: Label = Label.new()
		locked.text = TranslationServer.translate("SKILL_OPTION_LOCKED") % run.option_unlock_levels[slot]
		locked.add_theme_color_override("font_color", LOCKED_COLOR)
		row.add_child(locked)
		return row
	var pick: OptionButton = OptionButton.new()
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.add_item(TranslationServer.translate("SKILL_OPTION_NONE"))
	var current: StringName = SaveManager.get_skill_option(skill, slot)
	for i in options.size():
		pick.add_item("%s: %s" % [TranslationServer.translate(options[i].display_name), TranslationServer.translate(options[i].description)])
		if options[i].id == current:
			pick.select(i + 1)
		# 다른 칸에서 이미 고른 옵션은 못 고른다.
		for other in slots:
			if other != slot and SaveManager.get_skill_option(skill, other) == options[i].id:
				pick.set_item_disabled(i + 1, true)
	pick.item_selected.connect(func(index: int) -> void:
		SaveManager.set_skill_option(skill, &"" if index == 0 else options[index - 1].id, slot)
		SaveManager.save()
		on_changed.call())
	row.add_child(pick)
	return row
