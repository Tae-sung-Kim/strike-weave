class_name SkillScreen
extends CanvasLayer
# 책임: 메인 화면의 스킬 창. 왼쪽 = 재화로 스킬 해금, 오른쪽 = 조합표(해금한 스킬 둘로 새 스킬을 영구 해금, 재료는 그대로).
# 줄은 코드로 만든다(색 네모 + 이름·태그 + 버튼). open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 스킬 목록(run.skill_pool)과 스킬 조합표(run.fusions). 룬 합성은 RuneScreen.
@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
## 지금 쓰는 무기 이름 줄(목록은 그 무기로 쓸 수 있는 스킬만).
@export var wrong_weapon_text: String = "FUSE_WRONG_WEAPON"
## 조합 슬롯 크기와 빈 칸·결과 모름(???) 테두리 색. 조합할 수 있을 때 안내 줄(번역 키).
@export var slot_size: Vector2 = Vector2(66, 26)
@export var slot_empty_color: Color = Color(0.4, 0.4, 0.45)
@export var slot_unknown_color: Color = Color(0.85, 0.7, 0.3)
@export var fuse_hint: String = "FUSE_READY"
## 순서: 이름, 태그.
@export var skill_format: String = "%s · %s"
@export var owned_text: String = "MENU_OWNED"
## 오른쪽 탭(조합 / 강화)과 강화 항목 이름, 만든 조합 줄(%d / %d).
@export var right_tab_keys: Array[String] = ["TAB_SKILL_UPGRADE", "TAB_SKILL_FUSE"]
@export var stat_level: String = "SKILL_STAT_LEVEL"
@export var stat_shards: String = "SKILL_STAT_SHARDS"
@export var stat_cost: String = "SKILL_STAT_COST"
@export var stat_rate: String = "SKILL_STAT_RATE"
@export var discovered_format: String = "FUSE_DISCOVERED"
@export var discovered_chip_size: Vector2 = Vector2(112, 34)
@export var tab_keys: Array[String] = ["TAB_SKILLS_BASIC", "TAB_SKILLS_FUSED", "TAB_SKILLS_EXCLUSIVE"]
## %d = 비용.
@export var unlock_format: String = "MENU_UNLOCK"
@export var fuse_format: String = "FUSE_COST"
@export var fused_text: String = "FUSE_OWNED_TAG"
## 순서: 재료 A, 재료 B, 결과(또는 ???).
@export var recipe_format: String = "FUSE_PREVIEW"
@export var pick_hint: String = "FUSE_PICK_HINT"
@export var unknown_text: String = "FUSE_UNKNOWN"
@export var none_text: String = "FUSE_NONE"
@export var shards_format: String = "SKILL_LV_SHARDS"
@export var upgrade_format: String = "SKILL_UPGRADE_ROW"
@export var upgrade_cost_format: String = "SKILL_UPGRADE_COST"
@export var upgrade_max_text: String = "SKILL_UPGRADE_MAX"
## 스킬 줄의 조각 칸 폭(px).
@export var shards_width: float = 80.0
@export var header_color: Color = Color(1, 0.86, 0.5)
@export var stash_color: Color = Color(0.7, 0.75, 0.85)
## 결과 글자(번역 키)와 색. 성공률이 100% 미만일 때 성공률(rate_format)을 줄에 붙인다.
@export var fuse_ok_text: String = "FUSE_RESULT_OK"
@export var fuse_fail_text: String = "FUSE_RESULT_FAIL"
@export var upgrade_ok_text: String = "SKILL_UPGRADE_RESULT_OK"
@export var upgrade_fail_text: String = "SKILL_UPGRADE_RESULT_FAIL"
@export var rate_format: String = "FUSE_RATE"
@export var ok_color: Color = Color(1.0, 0.85, 0.3)
@export var fail_color: Color = Color(1.0, 0.45, 0.4)
@export var skill_font_size: int = 11
@export var swatch_size: Vector2 = Vector2(8, 8)
## 버튼 크기(줄 높이를 정한다).
@export var button_size: Vector2 = Vector2(90, 22)
## 해금한 스킬 카드(줄 전체가 눌림, 두 줄 글자) 크기.
@export var card_size: Vector2 = Vector2(0, 22)
@export var selected_color: Color = Color(0.25, 0.3, 0.5)

## 조합할 스킬로 고른 것(최대 둘, 셋째를 고르면 가장 먼저 고른 것이 빠진다).
var _picked: Array[SkillData] = []
## 방금 한 조합·합성·강화의 결과 글자와 색(다시 그려도 남는다. 새로 열거나 스킬을 다시 고르면 지운다).
var _message: String = ""
var _message_color: Color = Color.WHITE
var _banner: WeaponBanner = WeaponBanner.new()
var _tabs: ListTabs = ListTabs.new()
var _right_tabs: ListTabs = ListTabs.new()

@onready var currency_label: Label = $Root/Panel/Currency
@onready var skill_list: VBoxContainer = $Root/Panel/Columns/Skills/Scroll/Margin/List
@onready var recipe_list: VBoxContainer = $Root/Panel/Columns/Recipes/Scroll/Margin/List
@onready var close_button: Button = $Root/Panel/Close
var _tip: TipBar


func _ready() -> void:
	hide()
	close_button.pressed.connect(close)
	_space_out()
	_tip = TipBar.attach($Root/Panel, close_button)
	$Root/Panel/Columns/Skills/Header.hide()
	$Root/Panel/Columns/Recipes/Header.hide()
	$Root/Panel.add_child(_banner)
	$Root/Panel.move_child(_banner, 0)
	_banner.title_key = "MENU_SKILLS"
	_banner.take_label(currency_label)
	_banner.weapon_switched.connect(open)
	var rule: HSeparator = SectionBox.divider()
	$Root/Panel.add_child(rule)
	$Root/Panel.move_child(rule, 1)
	_tabs.setup(tab_keys, skill_font_size)
	var scroll: Node = skill_list.get_parent().get_parent()
	scroll.get_parent().add_child(_tabs)
	scroll.get_parent().move_child(_tabs, scroll.get_index())
	_tabs.changed.connect(func(_i: int) -> void: _refresh())
	_right_tabs.setup(right_tab_keys, skill_font_size)
	var right: Node = recipe_list.get_parent().get_parent()
	right.get_parent().add_child(_right_tabs)
	right.get_parent().move_child(_right_tabs, right.get_index())
	_right_tabs.changed.connect(func(_i: int) -> void: _refresh())
	SectionBox.wrap($Root/Panel/Columns/Skills)
	SectionBox.wrap($Root/Panel/Columns/Recipes)


func open() -> void:
	_tabs.reset()
	_right_tabs.reset()
	_picked.clear()
	_message = ""
	_refresh()
	show()
	close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## 목록을 다시 그린다. 포커스가 다시 만든 버튼에 있었으면 같은 자리 버튼으로 돌려준다(UiFocus).
func _refresh() -> void:
	var focus: Array[int] = UiFocus.remember($Root)
	_redraw()
	UiFocus.restore($Root, focus, close_button)


func _redraw() -> void:
	var currency: int = SaveManager.get_currency()
	currency_label.text = tr(currency_format) % NumberFormat.group(currency)
	_banner.refresh()
	var ids: Array = SaveManager.unlocked_skill_ids()
	_clear_rows(skill_list)
	var usable: Array[SkillData] = LoadoutSetup.usable(_listed_skills(ids), RunManager.weapon_type())
	# 합성 무기 전용 스킬은 세 번째 탭("◆ 전용 스킬")에만 모은다(합성 무기가 아니면 그 탭은 숨김).
	var has_exclusive: bool = usable.any(func(s: SkillData) -> bool: return s.is_exclusive())
	_tabs.set_tab_hidden(2, not has_exclusive)
	if not has_exclusive and _tabs.current_tab == 2:
		_tabs.select(0)
	for skill in usable:
		if _tab_of(skill) != _tabs.current_tab:
			continue
		skill_list.add_child(_make_skill_row(skill, currency, ids))
	if skill_list.get_child_count() == 0:
		skill_list.add_child(_label("LIST_EMPTY_SKILLS", true))
	_clear_rows(recipe_list)
	if _message != "":
		var msg: Label = _label(_message, true)
		msg.add_theme_color_override("font_color", _message_color)
		recipe_list.add_child(msg)
	recipe_list.add_child(_make_upgrade_view(currency) if _right_tabs.current_tab == 0 else _make_fuse_view(currency, ids))


## 스킬이 속한 탭: 0 기본, 1 조합 결과, 2 합성 무기 전용.
func _tab_of(skill: SkillData) -> int:
	if skill.is_exclusive():
		return 2
	return 1 if LoadoutSetup.is_fusion_result(run, skill) else 0

## 목록의 줄을 모두 지운다(헤더는 목록 밖에 있다).
func _clear_rows(list: VBoxContainer) -> void:
	for i in range(list.get_child_count() - 1, -1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()


func _make_skill_row(skill: SkillData, currency: int, ids: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var shards: int = SaveManager.stash_count("shards", skill.id)
	var level: int = SaveManager.get_skill_level(skill)
	var sub: String = tr(shards_format) % [level, shards] if shards > 0 or level > 0 else ""
	var text: String = skill.list_text(false)
	if SkillUnlock.is_unlocked(skill, ids):
		row.add_child(_make_card(skill, text))
		var status: Label = _fixed_label(sub if sub != "" else tr(shards_format) % [level, shards], 90.0)
		status.add_theme_color_override("font_color", Color(0.6, 0.6, 0.68))
		status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(status)
	else:
		var name_label: Label = _label(text, true)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.tooltip_text = SkillInfo.text(skill, null) + ("\n" + sub if sub != "" else "")
		name_label.mouse_filter = Control.MOUSE_FILTER_STOP
		row.add_child(name_label)
		var button: Button = _button(tr(unlock_format) % NumberFormat.group(SkillUnlock.price(skill, ids, run.skill_unlock_step, run.skill_unlock_max_scale)), not SkillUnlock.can_unlock(currency, skill, ids, run.skill_unlock_step, run.skill_unlock_max_scale))
		_tip.bind(button, name_label.tooltip_text)
		button.pressed.connect(_on_unlock_pressed.bind(skill))
		row.add_child(button)
	return row


func _swatch(color: Color) -> ColorRect:
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = swatch_size
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = color
	return swatch


## 영어처럼 긴 언어에서도 패널을 넘지 않게 끝을 … 으로 자른다(버튼 자리를 지킨다).
func _label(text: String, expand: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", skill_font_size)
	if expand:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _button(text: String, disabled: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", skill_font_size)
	button.disabled = disabled
	return button


func _on_unlock_pressed(skill: SkillData) -> void:
	SaveManager.try_unlock_skill(skill, run.skill_unlock_step, run.skill_unlock_max_scale)
	_refresh()




## 버튼과 같은 폭의 글자(보유·조합됨 줄이 버튼 줄과 줄이 맞게).
func _fixed_label(text: String, width: float = 0.0) -> Label:
	var label: Label = _label(text, false)
	label.custom_minimum_size.x = width if width > 0.0 else button_size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## 조합 재료로 고르는 토글(해금한 스킬 줄). 켜면 고른 것에 들어간다.
func _make_card(skill: SkillData, text: String) -> Button:
	var button: Button = _button(text, false)
	button.custom_minimum_size = card_size
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = SkillInfo.text(skill, null)
	_tip.bind(button, button.tooltip_text)
	var sel: StyleBoxFlat = _selected_style()
	button.add_theme_stylebox_override("pressed", sel)
	button.add_theme_stylebox_override("hover_pressed", sel)
	button.toggle_mode = true
	button.button_pressed = _picked.has(skill)
	button.toggled.connect(_on_pick_toggled.bind(skill))
	return button


func _on_pick_toggled(on: bool, skill: SkillData) -> void:
	_message = ""
	_picked.erase(skill)
	if on:
		_picked.append(skill)
		if _picked.size() > 2:
			_picked.pop_front()
	_right_tabs.select(1 if _picked.size() == 2 else 0)
	_refresh()


## 조합 탭: 고른 스킬 둘과 결과(아직 못 만든 결과는 ???), 조합 버튼, 만든 조합 목록.
func _make_fuse_view(currency: int, ids: Array) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	var a: SkillData = _picked[0] if _picked.size() > 0 else null
	var b: SkillData = _picked[1] if _picked.size() > 1 else null
	var recipe: FusionRecipe = Fusion.find(a, b, run.fusions)
	var made: bool = recipe != null and SkillUnlock.is_unlocked(recipe.result, ids)
	var wrong_weapon: bool = recipe != null and not recipe.result.usable_with(RunManager.weapon_type())
	var can_fuse: bool = recipe != null and not made and not wrong_weapon
	# 슬롯: [재료 A] + [재료 B] → [결과]. 결과는 조합할 수 있고 아직 못 만든 것이면 ???.
	var result_text: String = "?"
	var result_color: Color = slot_empty_color
	if recipe != null and not wrong_weapon:
		result_text = recipe.result.title(false) if made else "???"
		result_color = recipe.result.color() if made else slot_unknown_color
	var slots: HBoxContainer = HBoxContainer.new()
	slots.add_child(_make_slot(a.title(false) if a != null else "?", a.color() if a != null else slot_empty_color))
	slots.add_child(_label("+", false))
	slots.add_child(_make_slot(b.title(false) if b != null else "?", b.color() if b != null else slot_empty_color))
	slots.add_child(_label("→", false))
	slots.add_child(_make_slot(result_text, result_color))
	box.add_child(slots)
	# 안내 줄: 둘 고르기 전에는 규칙, 둘이면 조합 결과 이유.
	var status: String = tr(pick_hint)
	if _picked.size() == 2:
		if recipe == null:
			status = tr(none_text)
		elif wrong_weapon:
			status = tr(wrong_weapon_text)
		elif made:
			status = tr(fused_text)
		else:
			status = tr(fuse_hint)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_label(status.trim_prefix("→ ") + (_rate_text(recipe.success_rate) if can_fuse else ""), true))
	if can_fuse:
		var button: Button = _button(tr(fuse_format) % NumberFormat.group(SkillUnlock.price(recipe.result, ids, run.skill_unlock_step, run.skill_unlock_max_scale)), not SkillUnlock.can_fuse(currency, recipe, ids, run.skill_unlock_step, run.skill_unlock_max_scale))
		button.pressed.connect(_on_fuse_pressed.bind(recipe))
		row.add_child(button)
	box.add_child(row)
	box.add_child(_make_discovered(ids))
	return box


## 조합 슬롯 하나(테두리 색 = 스킬 색).
func _make_slot(text: String, color: Color, min_size: Vector2 = Vector2.ZERO) -> PanelContainer:
	var slot: PanelContainer = PanelContainer.new()
	slot.custom_minimum_size = slot_size if min_size == Vector2.ZERO else min_size
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.09)
	style.border_color = color
	style.set_border_width_all(1)
	style.set_content_margin_all(2)
	slot.add_theme_stylebox_override("panel", style)
	var label: Label = _label(text, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(label)
	return slot


func _on_fuse_pressed(recipe: FusionRecipe) -> void:
	_report(SaveManager.try_fuse(recipe, null, run.skill_unlock_step, run.skill_unlock_max_scale), fuse_ok_text, fuse_fail_text)
	_right_tabs.select(1)
	_picked.clear()
	_refresh()


## 강화 탭: 스킬 하나를 골랐을 때 항목 줄(레벨, 조각, 비용, 성공률) + 강화 버튼. 아니면 안내 글자.
func _make_upgrade_view(currency: int) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	if _picked.size() != 1:
		box.add_child(_label(tr(pick_hint), true))
		return box
	var skill: SkillData = _picked[0]
	var level: int = SaveManager.get_skill_level(skill)
	var shards: int = SaveManager.stash_count("shards", skill.id)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	var title: Label = _label(skill.title(false), true)
	title.add_theme_color_override("font_color", header_color)
	head.add_child(title)
	box.add_child(head)
	var info: PackedStringArray = SkillInfo.text(skill).split("
").slice(1)
	var info_label: Label = _label("
".join(info), true)
	info_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.78))
	box.add_child(info_label)
	# 단계별 공통 효과: 닿은 단계는 밝게, 아직인 단계는 회색.
	for perk in SkillUpgrade.perks(skill, run):
		var perk_text: String = "%s  %s" % [tr("PERK_LEVEL") % perk["level"], (tr(perk["key"]) % perk["value"] if "%" in tr(perk["key"]) else tr(perk["key"]))]
		var perk_label: Label = _label(perk_text, true)
		perk_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6) if level >= int(perk["level"]) else Color(0.5, 0.5, 0.56))
		box.add_child(perk_label)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	_stat_row(grid, stat_level, "%d / %d" % [level, run.skill_max_level])
	if level < run.skill_max_level:
		_stat_row(grid, stat_shards, "%d / %d" % [shards, SkillUpgrade.shards_needed(level)])
		_stat_row(grid, stat_cost, NumberFormat.group(SkillUpgrade.cost(run, level)))
		_stat_row(grid, stat_rate, "%d%%" % roundi(SkillUpgrade.success_rate(run, level, SaveManager.pity_bonus("s:" + String(skill.id), run)) * 100.0))
	box.add_child(_wrap_panel(grid))
	var option_row: Control = SkillOptionRow.build(skill, level, run, _refresh)
	if option_row != null:
		box.add_child(option_row)
	if level >= run.skill_max_level:
		box.add_child(_label(tr(upgrade_max_text), false))
	else:
		var can: bool = SkillUpgrade.can_upgrade(run, currency, shards, level)
		var button: Button = _button(tr(upgrade_cost_format) % NumberFormat.group(SkillUpgrade.cost(run, level)), not can)
		button.custom_minimum_size = Vector2(84, 26)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_on_upgrade_pressed.bind(skill))
		box.add_child(button)
	return box


func _stat_row(grid: GridContainer, key: String, value: String) -> void:
	var left: Label = _label(tr(key), false)
	left.add_theme_color_override("font_color", stash_color)
	left.custom_minimum_size.x = 90.0
	grid.add_child(left)
	grid.add_child(_label(value, true))


## 배경과 테두리가 있는 칸으로 감싼다.
func _wrap_panel(content: Control) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.16, 0.22)
	style.border_color = Color(0.32, 0.38, 0.55)
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	panel.add_child(content)
	return panel


func _on_upgrade_pressed(skill: SkillData) -> void:
	_report(SaveManager.try_upgrade_skill(skill, run), upgrade_ok_text, upgrade_fail_text)
	_refresh()


## 결과를 글자로 남긴다(성공·실패만. 할 수 없던 경우는 버튼이 꺼져 있어 거의 없다).
func _report(result: Fusion.Result, ok_key: String, fail_key: String) -> void:
	match result:
		Fusion.Result.SUCCESS:
			_message = tr(ok_key)
			_message_color = ok_color
		Fusion.Result.FAIL:
			_message = tr(fail_key)
			_message_color = fail_color
		_:
			_message = ""


## 성공률이 100% 미만이면 " · 성공 n%" 글자를, 아니면 빈 글자.
func _rate_text(rate: float) -> String:
	return tr(rate_format) % roundi(rate * 100.0) if rate < 1.0 else ""


## 고른 카드를 밝은 배경과 굵은 금색 테두리로 구분한다.
func _selected_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = selected_color
	style.border_color = header_color
	style.set_border_width_all(2)
	style.set_content_margin_all(4)
	return style


## 목록에 보일 스킬: 기본 스킬 전부 + 이미 조합해 얻은 결과 스킬(맨 아래, [조합] 표시).
func _listed_skills(ids: Array) -> Array[SkillData]:
	var out: Array[SkillData] = run.skill_pool.duplicate()
	for r in SkillUnlock.fusion_results(run.fusions):
		if SkillUnlock.is_unlocked(r, ids) and not out.has(r):
			out.append(r)
	return out


## 만든 조합 목록: 만든 건 스킬 이름(스킬 색), 아직 못 만든 건 ???. "n / 전체"로 목표를 보여 준다.
func _make_discovered(ids: Array) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	var chips: HFlowContainer = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 4)
	var made: int = 0
	var total: int = 0
	for recipe in run.fusions:
		if recipe == null or recipe.result == null or not recipe.result.usable_with(RunManager.weapon_type()):
			continue
		total += 1
		if SkillUnlock.is_unlocked(recipe.result, ids):
			made += 1
			# 만들면 규칙(재료 태그 둘)을 보여 준다.
			chips.add_child(_make_slot("%s\n%s + %s" % [recipe.result.title(false), SkillData.tag_name(recipe.tag_a), SkillData.tag_name(recipe.tag_b)], recipe.result.color(), discovered_chip_size))
		else:
			# 아직 못 만들면 재료 태그 하나만 힌트로 보여 준다.
			chips.add_child(_make_slot("???\n%s + ?" % SkillData.tag_name(recipe.tag_a), slot_empty_color, discovered_chip_size))
	var header: Label = _label(tr(discovered_format) % [made, total], false)
	header.add_theme_color_override("font_color", header_color)
	box.add_child(header)
	box.add_child(chips)
	return box


## 영역·목록 사이 여백(붙어 보이지 않게).
func _space_out() -> void:
	$Root/Panel.add_theme_constant_override("separation", 12)
	$Root/Panel/Columns.add_theme_constant_override("separation", 20)
	$Root/Panel/Columns/Skills.add_theme_constant_override("separation", 6)
	$Root/Panel/Columns/Recipes.add_theme_constant_override("separation", 6)
	skill_list.add_theme_constant_override("separation", 6)
	recipe_list.add_theme_constant_override("separation", 6)
