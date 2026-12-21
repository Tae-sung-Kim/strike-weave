extends RefCounted
# 책임: SkillScreen 오른쪽 칸(조합 탭, 강화 탭, 만든 조합 목록)의 줄과 칸을 만든다. 상태(고른 스킬, 결과 글자)와 글자·크기 설정은 SkillScreen(s)이 가진다.

var s: SkillScreen


func _init(screen: SkillScreen) -> void:
	s = screen


## 조합 탭: 고른 스킬 둘과 결과(아직 못 만든 결과는 ???), 조합 버튼, 만든 조합 목록.
func make_fuse_view(currency: int, ids: Array) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	var a: SkillData = s.picked[0] if s.picked.size() > 0 else null
	var b: SkillData = s.picked[1] if s.picked.size() > 1 else null
	var recipe: FusionRecipe = Fusion.find(a, b, Fusion.for_weapon(s.run.fusions, RunManager.weapon_type()))
	var made: bool = recipe != null and SkillUnlock.is_unlocked(recipe.result, ids)
	var wrong_weapon: bool = recipe != null and not recipe.result.usable_with(RunManager.weapon_type())
	var can_fuse: bool = recipe != null and not made and not wrong_weapon
	# 슬롯: [재료 A] + [재료 B] → [결과]. 결과는 조합할 수 있고 아직 못 만든 것이면 ???.
	var result_text: String = "?"
	var result_color: Color = s.slot_empty_color
	if recipe != null and not wrong_weapon:
		result_text = recipe.result.title(false) if made else "???"
		result_color = recipe.result.color() if made else s.slot_unknown_color
	var slots: HBoxContainer = HBoxContainer.new()
	slots.add_child(make_slot(a.title(false) if a != null else "?", a.color() if a != null else s.slot_empty_color))
	slots.add_child(s.make_label("+", false))
	slots.add_child(make_slot(b.title(false) if b != null else "?", b.color() if b != null else s.slot_empty_color))
	slots.add_child(s.make_label("→", false))
	slots.add_child(make_slot(result_text, result_color))
	box.add_child(slots)
	# 안내 줄: 둘 고르기 전에는 규칙, 둘이면 조합 결과 이유.
	var status: String = tr(s.pick_hint)
	if s.picked.size() == 2:
		if recipe == null:
			status = tr(s.none_text)
		elif wrong_weapon:
			status = tr(s.wrong_weapon_text)
		elif made:
			status = tr(s.fused_text)
		else:
			status = tr(s.fuse_hint)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(s.make_label(status.trim_prefix("→ ") + (_rate_text(recipe.success_rate) if can_fuse else ""), true))
	if can_fuse:
		var button: Button = s.make_button(tr(s.fuse_format) % NumberFormat.group(SkillUnlock.price(recipe.result, ids, s.run.skill_unlock_step, s.run.skill_unlock_max_scale)), not SkillUnlock.can_fuse(currency, recipe, ids, s.run.skill_unlock_step, s.run.skill_unlock_max_scale))
		button.pressed.connect(s.on_fuse_pressed.bind(recipe))
		row.add_child(button)
	box.add_child(row)
	box.add_child(make_discovered(ids))
	return box


## 조합 슬롯 하나(테두리 색 = 스킬 색).
func make_slot(text: String, color: Color, min_size: Vector2 = Vector2.ZERO) -> PanelContainer:
	var slot: PanelContainer = PanelContainer.new()
	slot.custom_minimum_size = s.slot_size if min_size == Vector2.ZERO else min_size
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = Color(0.06, 0.06, 0.09)
	style.border_color = color
	style.set_border_width_all(1)
	style.set_content_margin_all(2)
	slot.add_theme_stylebox_override("panel", style)
	var label: Label = s.make_label(text, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(label)
	return slot


## 강화 탭: 스킬 하나를 골랐을 때 항목 줄(레벨, 조각, 비용, 성공률) + 강화 버튼. 아니면 안내 글자.
func make_upgrade_view(currency: int) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	if s.picked.size() != 1:
		box.add_child(UiSkin.empty_hint(tr(s.pick_hint), s.skill_font_size))
		return box
	var skill: SkillData = s.picked[0]
	var level: int = SaveManager.get_skill_level(skill)
	var shards: int = SaveManager.stash_count("shards", skill.id)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	var title: Label = s.make_label(skill.title(false), true)
	title.add_theme_color_override("font_color", s.header_color)
	head.add_child(title)
	box.add_child(head)
	var info: PackedStringArray = SkillInfo.text(skill).split("
").slice(1)
	var info_label: Label = s.make_label("
".join(info), true)
	info_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	box.add_child(info_label)
	# 단계별 공통 효과: 닿은 단계는 밝게, 아직인 단계는 회색.
	for perk in SkillUpgrade.perks(skill, s.run):
		var perk_text: String = "%s  %s" % [tr("PERK_LEVEL") % perk["level"], (tr(perk["key"]) % perk["value"] if "%" in tr(perk["key"]) else tr(perk["key"]))]
		var perk_label: Label = s.make_label(perk_text, true)
		perk_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6) if level >= int(perk["level"]) else Color(0.5, 0.5, 0.56))
		box.add_child(perk_label)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	_stat_row(grid, s.stat_level, "%d / %d" % [level, s.run.skill_max_level])
	if level < s.run.skill_max_level:
		_stat_row(grid, s.stat_shards, "%d / %d" % [shards, SkillUpgrade.shards_needed(level)])
		_stat_row(grid, s.stat_cost, NumberFormat.group(SkillUpgrade.cost(s.run, level)))
		_stat_row(grid, s.stat_rate, "%d%%" % roundi(SkillUpgrade.success_rate(s.run, level, SaveManager.tx.pity_bonus("s:" + String(skill.id), s.run)) * 100.0))
	box.add_child(_wrap_panel(grid))
	var option_row: Control = SkillOptionRow.build(skill, level, s.run, s.refresh)
	if option_row != null:
		box.add_child(option_row)
	if level >= s.run.skill_max_level:
		box.add_child(s.make_label(tr(s.upgrade_max_text), false))
	else:
		var can: bool = SkillUpgrade.can_upgrade(s.run, currency, shards, level)
		var button: Button = s.make_button(tr(s.upgrade_cost_format) % NumberFormat.group(SkillUpgrade.cost(s.run, level)), not can)
		button.custom_minimum_size = Vector2(84, 26)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(s.on_upgrade_pressed.bind(skill))
		box.add_child(button)
	return box


func _stat_row(grid: GridContainer, key: String, value: String) -> void:
	var left: Label = s.make_label(tr(key), false)
	left.add_theme_color_override("font_color", s.stash_color)
	left.custom_minimum_size.x = 90.0
	grid.add_child(left)
	grid.add_child(s.make_label(value, true))


## 배경과 테두리가 있는 칸으로 감싼다.
func _wrap_panel(content: Control) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = Color(0.14, 0.16, 0.22)
	style.border_color = Color(0.32, 0.38, 0.55)
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(content)
	return panel


## 성공률이 100% 미만이면 " · 성공 n%" 글자를, 아니면 빈 글자.
func _rate_text(rate: float) -> String:
	return tr(s.rate_format) % roundi(rate * 100.0) if rate < 1.0 else ""



## 만든 조합 목록: 만든 건 스킬 이름(스킬 색), 아직 못 만든 건 ???. "n / 전체"로 목표를 보여 준다.
func make_discovered(ids: Array) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	var chips: HFlowContainer = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 4)
	var made: int = 0
	var total: int = 0
	for recipe in s.run.fusions:
		if recipe == null or recipe.result == null or not recipe.result.usable_with(RunManager.weapon_type()):
			continue
		total += 1
		if SkillUnlock.is_unlocked(recipe.result, ids):
			made += 1
			# 만들면 규칙(재료 태그 둘)을 보여 준다.
			chips.add_child(make_slot("%s\n%s + %s" % [recipe.result.title(false), SkillData.tag_name(recipe.tag_a), SkillData.tag_name(recipe.tag_b)], recipe.result.color(), s.discovered_chip_size))
		else:
			# 아직 못 만들면 재료 태그 하나만 힌트로 보여 준다.
			chips.add_child(make_slot("???\n%s + ?" % SkillData.tag_name(recipe.tag_a), s.slot_empty_color, s.discovered_chip_size))
	var header_text: String = tr(s.discovered_format) % [made, total] if total > 0 else tr("FUSE_FUSED_WEAPON_ONLY")
	var header: Label = s.make_label(header_text, false)
	header.add_theme_color_override("font_color", s.header_color)
	box.add_child(header)
	box.add_child(chips)
	return box


func make_skill_row(skill: SkillData, currency: int, ids: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var shards: int = SaveManager.stash_count("shards", skill.id)
	var level: int = SaveManager.get_skill_level(skill)
	var sub: String = tr(s.shards_format) % [level, shards] if shards > 0 or level > 0 else ""
	var text: String = skill.list_text(false)
	if SkillUnlock.is_unlocked(skill, ids):
		row.add_child(make_card(skill, text))
		var status: Label = _fixed_label(sub if sub != "" else tr(s.shards_format) % [level, shards], 90.0)
		status.add_theme_color_override("font_color", Color(0.6, 0.6, 0.68))
		status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(status)
	else:
		var name_label: Label = s.make_label(text, true)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size.x = 140.0
		name_label.tooltip_text = SkillInfo.text(skill, null) + ("\n" + sub if sub != "" else "")
		name_label.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(name_label)
		# 고유 속성 스킬: 조각 수는 이름 옆에 붙이고 해금 버튼만 둔다(줄이 넓어져 창이 밀리지 않게).
		if skill.needs_payment():
			name_label.text += "  " + tr("SKILL_TROPHY_SHARDS") % [shards, skill.trophy_shards]
			name_label.tooltip_text += "\n" + tr("SKILL_ELEMENT_HINT")
		# 보스 전리품 스킬은 살 수 없고 조각을 모아야 열린다.
		elif skill.is_trophy():
			var need: Label = _fixed_label(tr("SKILL_TROPHY_SHARDS") % [shards, skill.trophy_shards], 90.0)
			need.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
			need.tooltip_text = tr("SKILL_TROPHY_HINT")
			need.mouse_filter = Control.MOUSE_FILTER_STOP
			need.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(need)
			return row
		var button: Button = s.make_button(tr(s.unlock_format) % NumberFormat.group(SkillUnlock.price(skill, ids, s.run.skill_unlock_step, s.run.skill_unlock_max_scale)), not SkillUnlock.can_unlock(currency, skill, ids, s.run.skill_unlock_step, s.run.skill_unlock_max_scale, shards))
		s.tip.bind(button, name_label.tooltip_text)
		button.pressed.connect(s.on_unlock_pressed.bind(skill))
		row.add_child(button)
	return row


## 버튼과 같은 폭의 글자(보유·조합됨 줄이 버튼 줄과 줄이 맞게).
func _fixed_label(text: String, width: float = 0.0) -> Label:
	var label: Label = s.make_label(text, false)
	label.custom_minimum_size.x = width if width > 0.0 else s.button_size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## 조합 재료로 고르는 토글(해금한 스킬 줄). 켜면 고른 것에 들어간다.
func make_card(skill: SkillData, text: String) -> Button:
	var button: Button = s.make_button(text, false)
	button.custom_minimum_size = s.card_size
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = SkillInfo.text(skill, null)
	s.tip.bind(button, button.tooltip_text)
	var sel: StyleBoxFlat = _selected_style()
	button.add_theme_stylebox_override("pressed", sel)
	button.add_theme_stylebox_override("hover_pressed", sel)
	button.toggle_mode = true
	button.button_pressed = s.picked.has(skill)
	button.toggled.connect(s.on_pick_toggled.bind(skill))
	return button


## 고른 카드를 밝은 배경과 굵은 금색 테두리로 구분한다.
func _selected_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = s.selected_color
	style.border_color = s.header_color
	style.set_border_width_all(2)
	style.set_content_margin_all(4)
	return style

