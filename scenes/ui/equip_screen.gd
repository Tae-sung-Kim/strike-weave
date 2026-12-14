class_name EquipScreen
extends CanvasLayer
# 책임: 메인 화면의 장착 창. 스킬 칸(Q/W/E/R/F)을 고르고 해금한 스킬과 보관한 룬을 영구 장착한다(규칙은 LoadoutSetup, 저장은 SaveManager).
# 바꿈은 화면에서만 하고 "적용"을 눌러야 저장한다(룬이 사라지는 일을 되돌릴 수 있게). 취소·Esc = 버리고 닫기.
# 줄은 코드로 만든다. open()으로 열고 닫으면 closed.

signal closed

@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
@export var empty_text: String = "EQUIP_EMPTY"
@export var no_rune_text: String = "EQUIP_NO_RUNE"
@export var remove_lost_text: String = "EQUIP_REMOVE_LOST"
@export var remove_return_text: String = "EQUIP_REMOVE_RETURN"
@export var rune_first_text: String = "EQUIP_RUNE_FIRST"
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
@export var selected_modulate: Color = Color(1.4, 1.3, 1.0)
@export var dim_color: Color = Color(0.55, 0.55, 0.6)
## 고른 칸·지금 칸에 끼워진 스킬의 강조 색(배경, 테두리).
@export var select_bg: Color = Color(0.25, 0.3, 0.5)
@export var select_border: Color = Color(1.0, 0.86, 0.5)
@export var chip_alpha: float = 0.2

var _entries: Array = []
var _selected: int = 0
## 편집 중인 룬 보관함 복사본(적용 전에는 저장하지 않는다). 룬을 박으면 여기서 줄어든다.
var _stash: Dictionary = {}
## 이번 편집에서 새로 박은 룬이 있는 칸(칸 번호 → true). 빼면 보관함으로 돌아온다.
var _added: Dictionary = {}
var _apply_button: Button
var _skill_tabs: ListTabs = ListTabs.new()
var _rune_tabs: ListTabs = ListTabs.new()
var _banner: WeaponBanner = WeaponBanner.new()

@onready var currency_label: Label = $Root/Panel/Currency
@onready var slot_row: HBoxContainer = $Root/Panel/Slots
@onready var skill_list: VBoxContainer = $Root/Panel/Columns/Skills/Scroll/Margin/List
## 스크롤되지 않게 위에 고정하는 "룬 빼기" 버튼 자리.
@onready var rune_pin: VBoxContainer = $Root/Panel/Columns/Runes/Pin
@onready var rune_list: VBoxContainer = $Root/Panel/Columns/Runes/Scroll/Margin/List
@onready var close_button: Button = $Root/Panel/Close
var _tip: TipBar


func _ready() -> void:
	hide()
	close_button.pressed.connect(close)
	_space_out()
	_tip = TipBar.attach($Root/Panel, close_button)
	_build_footer()
	_add_tabs(_skill_tabs, skill_list, tab_skill_keys)
	_add_tabs(_rune_tabs, rune_list, tab_rune_keys)
	_put_pin_beside_tabs()
	SectionBox.wrap($Root/Panel/Columns/Skills)
	SectionBox.wrap($Root/Panel/Columns/Runes)
	var slot_rule: HSeparator = SectionBox.divider()
	$Root/Panel.add_child(slot_rule)
	$Root/Panel.move_child(slot_rule, $Root/Panel/Slots.get_index() + 1)
	$Root/Panel.add_child(_banner)
	$Root/Panel.move_child(_banner, 0)
	_banner.title_key = "MENU_EQUIP"
	_banner.take_label(currency_label)
	_banner.weapon_switched.connect(open)
	var rule: HSeparator = SectionBox.divider()
	$Root/Panel.add_child(rule)
	$Root/Panel.move_child(rule, 1)


func open() -> void:
	_entries = LoadoutSetup.fit(SaveManager.get_loadout(), Player.SKILL_ACTIONS.size())
	_stash = SaveManager.stash_runes().duplicate()
	_added.clear()
	_drop_unusable_slots()
	_skill_tabs.reset()
	_rune_tabs.reset()
	_selected = 0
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
	currency_label.text = tr(currency_format) % NumberFormat.group(SaveManager.get_currency())
	_banner.refresh()
	_apply_button.disabled = not _is_dirty()
	var skills: Array[SkillData] = _skills()
	var stash: Dictionary = _stash
	_clear(slot_row, 0)
	for i in _entries.size():
		slot_row.add_child(_make_slot(i, skills))
	_clear(skill_list, 0)
	for s in skills:
		if LoadoutSetup.is_fusion_result(run, s) != (_skill_tabs.current_tab == 1):
			continue
		skill_list.add_child(_make_skill_row(s))
	if skill_list.get_child_count() == 0:
		skill_list.add_child(_hint("LIST_EMPTY_EQUIP_SKILLS"))
	_clear(rune_pin, 0)
	rune_pin.add_child(_make_no_rune_row())
	_clear(rune_list, 0)
	for r in LoadoutSetup.all_runes(run):
		var is_fused: bool = not run.drop_runes.has(r)
		if stash.get(String(r.id), 0) > 0 and is_fused == (_rune_tabs.current_tab == 1):
			rune_list.add_child(_make_rune_row(r, stash))
	if rune_list.get_child_count() == 0:
		rune_list.add_child(_hint("LIST_EMPTY_RUNES"))


## 해금한 스킬만(장착할 수 있는 것).
func _skills() -> Array[SkillData]:
	return LoadoutSetup.usable(SkillUnlock.available(LoadoutSetup.all_skills(run), SaveManager.unlocked_skill_ids()), RunManager.weapon_type())


func _find_skill(skills: Array[SkillData], id: String) -> SkillData:
	for s in skills:
		if String(s.id) == id:
			return s
	return null


func _make_slot(i: int, skills: Array[SkillData]) -> Button:
	var skill: SkillData = _find_skill(skills, _entries[i]["skill"])
	var name_text: String = tr(empty_text) if skill == null else skill.name_text()
	var button: Button = Button.new()
	button.custom_minimum_size = slot_size
	button.text = "%s  %s" % [_key_text(Player.SKILL_ACTIONS[i]), name_text]
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", font_size)
	var slot_rune: ElementData = _find_rune(_entries[i]["rune"]) if skill != null and _entries[i]["rune"] != "" else null
	if slot_rune != null:
		button.text = "%s  %s" % [_key_text(Player.SKILL_ACTIONS[i]), skill.with_element(slot_rune).title()]
	button.tooltip_text = _info_with_rune(skill, slot_rune)
	_tip.bind(button, button.tooltip_text)
	if i == _selected:
		_apply_style(button, _box_style(select_bg, select_border, 2))
	button.pressed.connect(_on_slot_pressed.bind(i))
	return button


## 스킬 설명. 박힌 룬은 첫 줄(제목)에 붙여, 설명 카드가 한 줄로 잘려도 룬이 보이게 한다.
func _info_with_rune(skill: SkillData, rune: ElementData) -> String:
	var info: String = SkillInfo.text(skill, rune)
	if rune == null or info == "":
		return info
	var lines: PackedStringArray = info.split("\n")
	lines[0] += " · %s %s" % [tr("DETAIL_RUNE"), rune.name_text()]
	lines.remove_at(lines.size() - 1)  # 끝의 "박힌 룬" 줄은 제목에 옮겼으니 뺀다
	return "\n".join(lines)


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

func _find_rune(id: String) -> ElementData:
	for r in LoadoutSetup.all_runes(run):
		if String(r.id) == id:
			return r
	return null


## 스킬 줄: 이름·태그 + 버튼. 이미 장착한 스킬은 어두운 글자로 칸 번호를 붙인다.
func _make_skill_row(skill: SkillData) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var button: Button = Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = row_height
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", font_size)
	var at: int = _slot_of(String(skill.id))
	var prefix: String = "[%s] " % _key_text(Player.SKILL_ACTIONS[at]) if at >= 0 else ""
	button.text = prefix + skill.list_text()
	var row_rune: ElementData = _find_rune(_entries[at]["rune"]) if at >= 0 and _entries[at]["rune"] != "" else null
	button.tooltip_text = _info_with_rune(skill, row_rune)
	_tip.bind(button, button.tooltip_text)
	# 룬이 박힌 스킬은 룬을 먼저 빼야 비우거나 옮길 수 있다(룬이 같이 사라지는 사고를 막는다).
	if _would_lose_rune(skill):
		button.disabled = true
		button.text = prefix + skill.name_text() + " · " + tr(rune_first_text)
	if at == _selected:
		_apply_style(button, _box_style(select_bg, select_border, 2))
	elif at >= 0:
		button.modulate = dim_color
	button.pressed.connect(_on_skill_pressed.bind(skill))
	row.add_child(button)
	return row


func _slot_of(skill_id: String) -> int:
	for i in _entries.size():
		if _entries[i]["skill"] == skill_id:
			return i
	return -1


func _make_no_rune_row() -> Button:
	var button: Button = Button.new()
	# 문구로 구분: 저장돼 있던 룬은 빼면 사라지고, 이번에 새로 박은 룬은 보관함으로 돌아온다.
	var has_rune: bool = _entries[_selected]["rune"] != ""
	button.text = tr(no_rune_text) if not has_rune else tr(remove_return_text if LoadoutSetup.rune_is_new(_entries, _selected, _added) else remove_lost_text)
	button.disabled = not has_rune
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = row_height
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(_on_rune_pressed.bind(""))
	return button


## 룬 줄: 이름 × 보관 개수. 누르면 칸에 박고 1개 소비한다. 칸에 이미 룬이 있거나 보관함에 없으면 꺼진다(먼저 "룬 빼기"로 부순다).
func _make_rune_row(rune: ElementData, stash: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = swatch_size
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = rune.color
	row.add_child(swatch)
	var left: int = stash.get(String(rune.id), 0)
	var button: Button = Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = row_height
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", font_size)
	button.text = tr(rune_format) % [rune.name_text(), left]
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.disabled = left <= 0 or _entries[_selected]["skill"] == "" or _entries[_selected]["rune"] != ""
	var style: StyleBoxFlat = _box_style(Color(rune.color, chip_alpha), rune.color, 1)
	_apply_style(button, style)
	button.add_theme_stylebox_override("disabled", _box_style(Color(rune.color, chip_alpha * 0.5), Color(rune.color, 0.4), 1))
	button.pressed.connect(_on_rune_pressed.bind(String(rune.id)))
	row.add_child(button)
	return row


func _on_slot_pressed(i: int) -> void:
	_selected = i
	_refresh()


## 고른 칸에 스킬을 끼운다(화면에서만 바뀜, "적용"을 눌러야 저장). 이미 그 칸에 있는 스킬을 다시 누르면 비운다.
## 룬이 사라지는 동작(칸 비우기, 룬이 박힌 다른 칸에서 옮겨 오기)은 막혀 있다: 먼저 룬을 뺀다.
func _on_skill_pressed(skill: SkillData) -> void:
	if _would_lose_rune(skill):
		return
	var id: String = String(skill.id)
	_entries = LoadoutSetup.equip_skill(_entries, _selected, "" if _entries[_selected]["skill"] == id else id)
	_refresh()


## 이 스킬을 누르면 박힌 룬이 사라지나(칸 비우기, 룬이 박힌 다른 칸에서 옮겨 오기).
func _would_lose_rune(skill: SkillData) -> bool:
	var id: String = String(skill.id)
	return LoadoutSetup.lost_rune(_entries, _selected, "" if _entries[_selected]["skill"] == id else id) != ""


## 룬을 박는다(편집 중인 보관함에서 1개 소비). rune_id가 ""이면 박힌 룬을 뺀다: 이번 편집에서 새로 박은 룬은 보관함으로 돌아오고, 저장 전부터 박혀 있던 룬은 적용하면 사라진다.
func _on_rune_pressed(rune_id: String) -> void:
	var result: Dictionary = LoadoutSetup.equip_rune(_entries, _selected, rune_id, _stash, _added)
	_entries = result["entries"]
	_stash = result["stash"]
	_added = result["added"]
	_refresh()


## 바꾼 게 있나(적용 버튼을 켜는 조건).
func _is_dirty() -> bool:
	return _entries != LoadoutSetup.fit(SaveManager.get_loadout(), Player.SKILL_ACTIONS.size()) or _stash != SaveManager.stash_runes()


## 장착과 룬 보관 개수를 한꺼번에 저장하고 닫는다. 저장 실패면 저장된 쪽으로 되돌리고 열어 둔다.
func _on_apply_pressed() -> void:
	if SaveManager.set_loadout_and_runes(_entries, _stash):
		close()
		return
	_entries = LoadoutSetup.fit(SaveManager.get_loadout(), Player.SKILL_ACTIONS.size())
	_stash = SaveManager.stash_runes().duplicate()
	_added.clear()
	_drop_unusable_slots()
	_skill_tabs.reset()
	_rune_tabs.reset()
	_refresh()


## 헤더(첫 줄)를 두고 지운다. keep = 남길 앞쪽 자식 수.
func _clear(list: Container, keep: int) -> void:
	for i in range(list.get_child_count() - 1, keep - 1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()


func _key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null:
			return key_event.as_text_physical_keycode()
	return ""


## 테두리 색 칸 스타일(고른 칸·끼워진 스킬은 굵은 금색, 룬은 룬 색).
func _box_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(3)
	return style


func _apply_style(button: Button, style: StyleBoxFlat) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)


## 아래 버튼 줄: [적용] [취소]. 취소(닫기·Esc)는 편집 중인 바꿈을 버린다.
func _build_footer() -> void:
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 8)
	var panel: Node = close_button.get_parent()
	panel.add_child(footer)
	panel.move_child(footer, close_button.get_index())
	_apply_button = Button.new()
	_apply_button.text = tr(apply_text)
	_apply_button.custom_minimum_size = close_button.custom_minimum_size
	_apply_button.pressed.connect(_on_apply_pressed)
	close_button.reparent(footer)
	close_button.text = tr(cancel_text)
	footer.add_child(_apply_button)
	footer.move_child(_apply_button, 0)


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
	var result: Dictionary = LoadoutSetup.drop_unusable(_entries, ids, _stash)
	_entries = result["entries"]
	_stash = result["stash"]


## 목록이 비었을 때 보여 주는 안내 글(번역 키).
func _hint(key: String) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.68))
	return label


## 영역·목록 사이 여백(붙어 보이지 않게).
func _space_out() -> void:
	$Root/Panel.add_theme_constant_override("separation", 6)
	$Root/Panel/Columns.add_theme_constant_override("separation", 20)
	$Root/Panel/Columns/Skills.add_theme_constant_override("separation", 6)
	$Root/Panel/Columns/Runes.add_theme_constant_override("separation", 6)
	skill_list.add_theme_constant_override("separation", 4)
	rune_list.add_theme_constant_override("separation", 4)

