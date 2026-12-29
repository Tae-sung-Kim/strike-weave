class_name EquipScreen
extends CanvasLayer
# 책임: 메인 화면의 장착 창. 스킬 칸(Q/W/E/R/F)을 고르고 해금한 스킬과 보관한 룬을 영구 장착한다(규칙은 LoadoutSetup, 저장은 SaveManager).
# 바꿈은 화면에서만 하고 "적용"을 눌러야 저장한다(룬이 사라지는 일을 되돌릴 수 있게). 취소·Esc = 버리고 닫기.
# 줄은 코드로 만든다. open()으로 열고 닫으면 closed.

signal closed

const Rows = preload("res://scenes/ui/equip_rows.gd")

@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
@export var empty_text: String = "EQUIP_EMPTY"
@export var no_rune_text: String = "EQUIP_NO_RUNE"
@export var remove_lost_text: String = "EQUIP_REMOVE_LOST"
@export var remove_return_text: String = "EQUIP_REMOVE_RETURN"
@export var rune_first_text: String = "EQUIP_RUNE_FIRST"
@export var one_fixed_text: String = "EQUIP_ONE_FIXED"
@export var tab_skill_keys: Array[String] = ["TAB_BASIC", "TAB_FUSED"]
@export var tab_rune_keys: Array[String] = ["TAB_BASIC", "TAB_RUNE_FUSED"]
@export var apply_text: String = "EQUIP_APPLY"
@export var cancel_text: String = "EQUIP_CANCEL"
@export var rune_format: String = "EQUIP_RUNE_ROW"
@export var skill_format: String = "%s · %s"
@export var slot_size: Vector2 = Vector2(108, 28)
@export var row_height: float = 18.0
@export var swatch_size: Vector2 = Vector2(8, 8)
@export var font_size: int = 11
@export var dim_color: Color = Color(0.55, 0.55, 0.6)
## 고른 칸·지금 칸에 끼워진 스킬의 강조 색(배경, 테두리).
@export var select_bg: Color = Color(0.25, 0.3, 0.5)
@export var select_border: Color = Color(1.0, 0.86, 0.5)
@export var chip_alpha: float = 0.2
## 콤보 미리보기 글자 색(오름, 내림).
@export var combo_good: Color = Color(0.55, 1.0, 0.6)
@export var combo_bad: Color = Color(1.0, 0.5, 0.5)

var entries: Array = []
var selected: int = 0
## 편집 중인 룬 보관함 복사본(적용 전에는 저장하지 않는다). 룬을 박으면 여기서 줄어든다.
var _stash: Dictionary = {}
## 이번 편집에서 새로 박은 룬이 있는 칸(칸 번호 → true). 빼면 보관함으로 돌아온다.
var added: Dictionary = {}
var _apply_button: Button
var _skill_tabs: ListTabs = ListTabs.new()
var _rune_tabs: ListTabs = ListTabs.new()
var _banner: WeaponBanner = WeaponBanner.new()
var _rows: Rows = Rows.new(self)
var _combo_line: HFlowContainer = HFlowContainer.new()

@onready var currency_label: Label = $Root/Panel/Currency
@onready var slot_row: HBoxContainer = $Root/Panel/Slots
@onready var skill_list: VBoxContainer = $Root/Panel/Columns/Skills/Scroll/Margin/List
## 스크롤되지 않게 위에 고정하는 "룬 빼기" 버튼 자리.
@onready var rune_pin: VBoxContainer = $Root/Panel/Columns/Runes/Pin
@onready var rune_list: VBoxContainer = $Root/Panel/Columns/Runes/Scroll/Margin/List
@onready var close_button: Button = $Root/Panel/Close
var tip: TipBar


func _ready() -> void:
	UiSkin.frame($Root/Back)
	hide()
	close_button.pressed.connect(close)
	_space_out()
	tip = TipBar.attach($Root/Panel, close_button)
	_build_footer()
	_add_tabs(_skill_tabs, skill_list, tab_skill_keys)
	_add_tabs(_rune_tabs, rune_list, tab_rune_keys)
	_put_pin_beside_tabs()
	SectionBox.wrap($Root/Panel/Columns/Skills)
	SectionBox.wrap($Root/Panel/Columns/Runes)
	_combo_line.alignment = FlowContainer.ALIGNMENT_CENTER
	_combo_line.add_theme_constant_override("h_separation", 12)
	$Root/Panel.add_child(_combo_line)
	$Root/Panel.move_child(_combo_line, $Root/Panel/Slots.get_index() + 1)
	var slot_rule: HSeparator = SectionBox.divider()
	$Root/Panel.add_child(slot_rule)
	$Root/Panel.move_child(slot_rule, _combo_line.get_index() + 1)
	$Root/Panel.add_child(_banner)
	$Root/Panel.move_child(_banner, 0)
	_banner.title_key = "MENU_EQUIP"
	_banner.take_label(currency_label)
	_banner.weapon_switched.connect(open)
	var rule: HSeparator = SectionBox.divider()
	$Root/Panel.add_child(rule)
	$Root/Panel.move_child(rule, 1)


func open() -> void:
	entries = RunLoadout.saved_or_start(run, RunManager.weapon(), Player.SKILL_ACTIONS.size())
	_stash = SaveManager.stash_runes().duplicate()
	added.clear()
	_drop_unusable_slots()
	_skill_tabs.reset()
	_rune_tabs.reset()
	selected = 0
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
	UiFocus.redraw($Root, _redraw, close_button)


func _redraw() -> void:
	currency_label.text = tr(currency_format) % NumberFormat.group(SaveManager.get_currency())
	_banner.refresh()
	_apply_button.disabled = not _is_dirty()
	var skills: Array[SkillData] = _skills()
	var stash: Dictionary = _stash
	_clear(slot_row, 0)
	for i in entries.size():
		slot_row.add_child(_rows.make_slot(i, skills))
	_clear(_combo_line, 0)
	_rows.fill_combo_line(_combo_line)
	_clear(skill_list, 0)
	for s in skills:
		if LoadoutSetup.is_fusion_result(run, s) != (_skill_tabs.current_tab == 1):
			continue
		skill_list.add_child(_rows.make_skill_row(s))
	if skill_list.get_child_count() == 0:
		skill_list.add_child(_rows.hint("LIST_EMPTY_EQUIP_SKILLS"))
	_clear(rune_pin, 0)
	rune_pin.add_child(_rows.make_no_rune_row())
	_clear(rune_list, 0)
	for r in LoadoutSetup.all_runes(run):
		var is_fused: bool = not run.drop_runes.has(r)
		if stash.get(String(r.id), 0) > 0 and is_fused == (_rune_tabs.current_tab == 1):
			rune_list.add_child(_rows.make_rune_row(r, stash))
	if rune_list.get_child_count() == 0:
		rune_list.add_child(_rows.hint("LIST_EMPTY_RUNES"))


## 해금한 스킬만(장착할 수 있는 것).
func _skills() -> Array[SkillData]:
	return LoadoutSetup.usable(SkillUnlock.available(LoadoutSetup.all_skills(run), SaveManager.unlocked_skill_ids()), RunManager.weapon_type())


## "룬 빼기" 버튼을 룬 탭 줄 옆에 놓는다(탭은 제 크기, 버튼이 남은 폭을 채움).
func _put_pin_beside_tabs() -> void:
	var holder: Node = _rune_tabs.get_parent()
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	holder.add_child(bar)
	holder.move_child(bar, _rune_tabs.get_index())
	_rune_tabs.reparent(bar)
	rune_pin.reparent(bar)
	rune_pin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rune_tabs.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_rune_tabs.clip_tabs = false


func on_slot_pressed(i: int) -> void:
	selected = i
	_refresh()


## 고른 칸에 스킬을 끼운다(화면에서만 바뀜, "적용"을 눌러야 저장). 이미 그 칸에 있는 스킬을 다시 누르면 비운다.
## 룬이 사라지는 동작(칸 비우기, 룬이 박힌 다른 칸에서 옮겨 오기)은 막혀 있다: 먼저 룬을 뺀다.
func on_skill_pressed(skill: SkillData) -> void:
	if blocked_reason(skill) != "":
		return
	var id: String = String(skill.id)
	entries = LoadoutSetup.equip_skill(entries, selected, "" if entries[selected]["skill"] == id else id)
	_refresh()


## 이 스킬을 누르면 박힌 룬이 사라지나(칸 비우기, 룬이 박힌 다른 칸에서 옮겨 오기).
func would_lose_rune(skill: SkillData) -> bool:
	var id: String = String(skill.id)
	return LoadoutSetup.lost_rune(entries, selected, "" if entries[selected]["skill"] == id else id) != ""


## 이 스킬을 고른 칸에 못 누르는 까닭(번역 키), 누를 수 있으면 "". 룬이 사라지는 동작, 룬이 박힌 칸에 고유 속성 스킬 넣기, 고유 속성 스킬 두 개.
func blocked_reason(skill: SkillData) -> String:
	var here: bool = entries[selected]["skill"] == String(skill.id)
	if would_lose_rune(skill) or (skill.element_locked and not here and entries[selected]["rune"] != ""):
		return rune_first_text
	if LoadoutSetup.locked_taken(entries, selected, skill, _skills()):
		return one_fixed_text
	return ""


## 고른 칸의 스킬이 고유 속성 스킬인가(룬을 박을 수 없다).
func selected_locked() -> bool:
	for s in _skills():
		if String(s.id) == entries[selected]["skill"]:
			return s.element_locked
	return false


## 룬을 박는다(편집 중인 보관함에서 1개 소비). rune_id가 ""이면 박힌 룬을 뺀다: 이번 편집에서 새로 박은 룬은 보관함으로 돌아오고, 저장 전부터 박혀 있던 룬은 적용하면 사라진다.
func on_rune_pressed(rune_id: String) -> void:
	if rune_id != "" and selected_locked():
		return
	var result: Dictionary = LoadoutSetup.equip_rune(entries, selected, rune_id, _stash, added)
	entries = result["entries"]
	_stash = result["stash"]
	added = result["added"]
	_refresh()


## 바꾼 게 있나(적용 버튼을 켜는 조건).
func _is_dirty() -> bool:
	return entries != RunLoadout.saved_or_start(run, RunManager.weapon(), Player.SKILL_ACTIONS.size()) or _stash != SaveManager.stash_runes()


## 장착과 룬 보관 개수를 한꺼번에 저장하고 닫는다. 저장 실패면 저장된 쪽으로 되돌리고 열어 둔다.
func _on_apply_pressed() -> void:
	if SaveManager.set_loadout_and_runes(entries, _stash):
		close()
		return
	entries = RunLoadout.saved_or_start(run, RunManager.weapon(), Player.SKILL_ACTIONS.size())
	_stash = SaveManager.stash_runes().duplicate()
	added.clear()
	_drop_unusable_slots()
	_skill_tabs.reset()
	_rune_tabs.reset()
	_refresh()


## 지금 장착으로 연습장에 간다. 저장에 실패하면 창에 남는다.
func _on_training_pressed() -> void:
	leave()
	if not visible:
		Events.training_requested.emit()


## 다른 탭으로 넘어갈 때: 바뀐 게 있으면 적용(저장)하고 닫는다. 저장에 실패하면 열어 둔다(SkillHub가 탭을 그대로 둔다).
func leave() -> void:
	if _is_dirty():
		_on_apply_pressed()
	else:
		close()


## 헤더(첫 줄)를 두고 지운다. keep = 남길 앞쪽 자식 수.
func _clear(list: Container, keep: int) -> void:
	for i in range(list.get_child_count() - 1, keep - 1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()


## 아래 버튼 줄: [적용] [취소]. 취소(닫기·Esc)는 편집 중인 바꿈을 버린다.
func _build_footer() -> void:
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 8)
	var panel: Node = close_button.get_parent()
	panel.add_child(footer)
	panel.move_child(footer, close_button.get_index())
	_apply_button = Button.new()
	_apply_button.text = apply_text
	_apply_button.custom_minimum_size = close_button.custom_minimum_size
	_apply_button.pressed.connect(_on_apply_pressed)
	close_button.reparent(footer)
	close_button.text = cancel_text
	footer.add_child(_apply_button)
	footer.move_child(_apply_button, 0)
	var training_button: Button = Button.new()
	training_button.text = "TRAINING_START"
	training_button.tooltip_text = "TRAINING_START_TIP"
	training_button.custom_minimum_size = close_button.custom_minimum_size
	training_button.pressed.connect(_on_training_pressed)
	footer.add_child(training_button)


## 목록(Scroll 안의 List) 위에 탭 줄을 끼운다. 탭을 바꾸면 다시 그린다.
func _add_tabs(tabs: ListTabs, list: Control, keys: Array[String]) -> void:
	var scroll: Node = list.get_parent().get_parent()
	tabs.setup(keys, font_size)
	scroll.get_parent().add_child(tabs)
	scroll.get_parent().move_child(tabs, scroll.get_index())
	tabs.changed.connect(func(_i: int) -> void: _refresh())


## 지금 무기로 못 쓰는 스킬이 든 칸을 비운다(룬은 보관함으로 돌려줌). 적용을 눌러야 저장된다.
func _drop_unusable_slots() -> void:
	var ids: Array = []
	for s in _skills():
		ids.append(String(s.id))
	var result: Dictionary = LoadoutSetup.drop_unusable(entries, ids, _stash)
	entries = result["entries"]
	_stash = result["stash"]


## 영역·목록 사이 여백(붙어 보이지 않게).
func _space_out() -> void:
	$Root/Panel.add_theme_constant_override("separation", 6)
	$Root/Panel/Columns.add_theme_constant_override("separation", 20)
	$Root/Panel/Columns/Skills.add_theme_constant_override("separation", 6)
	$Root/Panel/Columns/Runes.add_theme_constant_override("separation", 6)
	skill_list.add_theme_constant_override("separation", 4)
	rune_list.add_theme_constant_override("separation", 4)

