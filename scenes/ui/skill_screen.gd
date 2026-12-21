class_name SkillScreen
extends CanvasLayer
# 책임: 메인 화면의 스킬 창. 왼쪽 = 재화로 스킬 해금, 오른쪽 = 조합표(해금한 스킬 둘로 새 스킬을 영구 해금, 재료는 그대로).
# 줄은 코드로 만든다(색 네모 + 이름·태그 + 버튼). open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

const TabViews = preload("res://scenes/ui/skill_tab_views.gd")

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
## 버튼 크기(줄 높이를 정한다).
@export var button_size: Vector2 = Vector2(90, 22)
## 해금한 스킬 카드(줄 전체가 눌림, 두 줄 글자) 크기.
@export var card_size: Vector2 = Vector2(0, 22)
@export var selected_color: Color = Color(0.25, 0.3, 0.5)

## 조합할 스킬로 고른 것(최대 둘, 셋째를 고르면 가장 먼저 고른 것이 빠진다).
var picked: Array[SkillData] = []
## 조합 전 확인 창.
var _confirm: ConfirmDialog = ConfirmDialog.new()
## 방금 한 조합·합성·강화의 결과 글자와 색(다시 그려도 남는다. 새로 열거나 스킬을 다시 고르면 지운다).
var _message: String = ""
var _message_color: Color = Color.WHITE
var _banner: WeaponBanner = WeaponBanner.new()
var _tabs: ListTabs = ListTabs.new()
var _right_tabs: ListTabs = ListTabs.new()
var _views: TabViews = TabViews.new(self)

@onready var currency_label: Label = $Root/Panel/Currency
@onready var skill_list: VBoxContainer = $Root/Panel/Columns/Skills/Scroll/Margin/List
@onready var recipe_list: VBoxContainer = $Root/Panel/Columns/Recipes/Scroll/Margin/List
@onready var close_button: Button = $Root/Panel/Close
var tip: TipBar


func _ready() -> void:
	UiSkin.frame($Root/Back)
	hide()
	close_button.pressed.connect(close)
	_space_out()
	tip = TipBar.attach($Root/Panel, close_button)
	$Root/Panel/Columns/Skills/Header.hide()
	$Root/Panel/Columns/Recipes/Header.hide()
	$Root/Panel.add_child(_banner)
	add_child(_confirm)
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
	_tabs.changed.connect(func(_i: int) -> void: refresh())
	_right_tabs.setup(right_tab_keys, skill_font_size)
	var right: Node = recipe_list.get_parent().get_parent()
	right.get_parent().add_child(_right_tabs)
	right.get_parent().move_child(_right_tabs, right.get_index())
	_right_tabs.changed.connect(func(_i: int) -> void: refresh())
	SectionBox.wrap($Root/Panel/Columns/Skills)
	SectionBox.wrap($Root/Panel/Columns/Recipes)


func open() -> void:
	_tabs.reset()
	_right_tabs.reset()
	picked.clear()
	_message = ""
	refresh()
	show()
	close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _confirm.visible:
		return
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## 목록을 다시 그린다. 포커스가 다시 만든 버튼에 있었으면 같은 자리 버튼으로 돌려준다(UiFocus).
func refresh() -> void:
	UiFocus.redraw($Root, _redraw, close_button)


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
		skill_list.add_child(_views.make_skill_row(skill, currency, ids))
	if skill_list.get_child_count() == 0:
		skill_list.add_child(make_label("LIST_EMPTY_SKILLS", true))
	_clear_rows(recipe_list)
	if _message != "":
		var msg: Label = make_label(_message, true)
		msg.add_theme_color_override("font_color", _message_color)
		recipe_list.add_child(msg)
	recipe_list.add_child(_views.make_upgrade_view(currency) if _right_tabs.current_tab == 0 else _views.make_fuse_view(currency, ids))


## 스킬이 속한 탭: 0 기본, 1 조합 결과, 2 합성 무기 전용. 조합으로 얻은 스킬은 합성 무기 전용이어도 조합 탭.
func _tab_of(skill: SkillData) -> int:
	if LoadoutSetup.is_fusion_result(run, skill):
		return 1
	return 2 if skill.is_exclusive() else 0

## 목록의 줄을 모두 지운다(헤더는 목록 밖에 있다).
func _clear_rows(list: VBoxContainer) -> void:
	for i in range(list.get_child_count() - 1, -1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()


## 영어처럼 긴 언어에서도 패널을 넘지 않게 끝을 … 으로 자른다(버튼 자리를 지킨다).
func make_label(text: String, expand: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", skill_font_size)
	if expand:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func make_button(text: String, disabled: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", skill_font_size)
	button.disabled = disabled
	return button


func on_unlock_pressed(skill: SkillData) -> void:
	SaveManager.tx.try_unlock_skill(skill, run.skill_unlock_step, run.skill_unlock_max_scale)
	refresh()




func on_pick_toggled(on: bool, skill: SkillData) -> void:
	_message = ""
	picked.erase(skill)
	if on:
		picked.append(skill)
		if picked.size() > 2:
			picked.pop_front()
	_right_tabs.select(1 if picked.size() == 2 else 0)
	refresh()




## 조합 전에 확인: 재료 둘(남는다)과 값, 성공률이 100% 미만이면 실패하면 재화를 잃는다는 경고.
func on_fuse_pressed(recipe: FusionRecipe) -> void:
	var price: int = SkillUnlock.price(recipe.result, SaveManager.unlocked_skill_ids(), run.skill_unlock_step, run.skill_unlock_max_scale)
	var items: PackedStringArray = [" + ".join(PackedStringArray(picked.map(func(sk: SkillData) -> String: return tr(sk.display_name)))), tr("CONFIRM_COST") % NumberFormat.group(price)]
	var warnings: PackedStringArray = []
	if recipe.success_rate < 1.0:
		warnings.append(tr("CONFIRM_FAIL_GOLD") % roundi(recipe.success_rate * 100.0))
	_confirm.open("FUSE_ASK", items, warnings, tr(fuse_format) % NumberFormat.group(price), _do_fuse.bind(recipe))


func _do_fuse(recipe: FusionRecipe) -> void:
	_report(SaveManager.tx.try_fuse(recipe, null, run.skill_unlock_step, run.skill_unlock_max_scale), fuse_ok_text, fuse_fail_text)
	_right_tabs.select(1)
	picked.clear()
	refresh()




func on_upgrade_pressed(skill: SkillData) -> void:
	_report(SaveManager.tx.try_upgrade_skill(skill, run), upgrade_ok_text, upgrade_fail_text)
	refresh()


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



## 목록에 보일 스킬: 기본 스킬 전부 + 이미 조합해 얻은 결과 스킬(맨 아래, [조합] 표시).
func _listed_skills(ids: Array) -> Array[SkillData]:
	var out: Array[SkillData] = run.skill_pool.duplicate()
	out.append_array(run.trophy_skills)
	out.append_array(run.element_skills)
	for r in SkillUnlock.fusion_results(run.fusions):
		if SkillUnlock.is_unlocked(r, ids) and not out.has(r):
			out.append(r)
	return out




## 영역·목록 사이 여백(붙어 보이지 않게).
func _space_out() -> void:
	$Root/Panel.add_theme_constant_override("separation", 12)
	$Root/Panel/Columns.add_theme_constant_override("separation", 20)
	$Root/Panel/Columns/Skills.add_theme_constant_override("separation", 6)
	$Root/Panel/Columns/Recipes.add_theme_constant_override("separation", 6)
	skill_list.add_theme_constant_override("separation", 6)
	recipe_list.add_theme_constant_override("separation", 6)
