class_name LookScreen
extends CanvasLayer
# 책임: 메인 화면의 외형 창. 왼쪽에 고르는 무기를 든 캐릭터 미리보기, 오른쪽에 부위별(LookSelect.ORDER) 선택지. 판매 외형은 적용할 때 산다.
# 고르는 동안은 미리보기만 바뀌고, "적용"을 눌러야 저장된다(무기 장착 포함). 닫기는 고른 것을 버린다. open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

@export var run: RunData
## 부위 제목 번역 키(LookData.Slot 순서).
@export var slot_titles: Array[String] = ["LOOK_SLOT_GENDER", "LOOK_SLOT_HAIR", "LOOK_SLOT_ACCESSORY", "LOOK_SLOT_HEADGEAR", "LOOK_SLOT_FACE", "LOOK_SLOT_CLOAK", "LOOK_SLOT_GLOVES", "LOOK_SLOT_SHOES", "LOOK_SLOT_WEAPON_SKIN"]
@export var choice_size: Vector2 = Vector2(64, 18)
@export var selected_color: Color = Color(0.3, 0.26, 0.12)
@export var selected_border: Color = Color(1, 0.86, 0.5)
@export var slot_title_color: Color = Color(1, 0.86, 0.5)

## 부위마다 선택지 버튼(LookData.Slot 순서, 선택지가 없는 부위는 빈 목록).
var _choices: Array[Array] = []
## 강화 미리보기 단계 번호(0 = 장식 없음, 1~7 = LevelTiers.STEPS 순서)와 그 글자.
var _preview_step: int = 0
var _preview_label: Label = Label.new()
## 지금 쓰는 무기를 고르는 드롭다운(보유한 무기만).
var _weapon_pick: OptionButton = OptionButton.new()
var _weapon_list: Array[WeaponData] = []
var _apply_button: Button = Button.new()
## 외형 / 장신구 탭.
var _gear: LookGearPage = LookGearPage.new()
var _options: Control
var _preview_row: Control
var _tab_look: Button = Button.new()
var _tab_gear: Button = Button.new()
## 고르는 중인 값(적용 전). 부위 키(LookSelect.KEYS) → 외형 id, 그리고 무기.
var _pending: Dictionary = {}
var _pending_weapon: WeaponData

@onready var panel: VBoxContainer = $Root/Panel
@onready var currency_label: Label = $Root/Panel/Currency
@onready var close_button: Button = $Root/Panel/Close
@onready var stage: MenuStage = $Root/Stage


func _ready() -> void:
	UiSkin.frame($Root/Back)
	hide()
	close_button.pressed.connect(close)
	_apply_button.pressed.connect(_apply)
	_build()


func open() -> void:
	_pending = SaveManager.get_selected_look().duplicate()
	_lock_choices()
	_pending_weapon = RunManager.weapon()
	_gear.load_from_save()
	_refresh()
	_tab_look.button_pressed = true
	_show_tab(0)
	_reset_preview_step()
	show()
	_update_preview()
	if not _choices.is_empty() and not _choices[0].is_empty():
		(_choices[0][0] as Button).grab_focus()


## 업적 보상 외형은 달성해야 고를 수 있다(잠긴 것은 눌리지 않고, 올려 두면 어느 업적인지 보인다).
## 판매 외형은 안 샀어도 골라 미리 볼 수 있고, 적용할 때 값을 낸다.
func _lock_choices() -> void:
	for buttons in _choices:
		for b: Button in buttons:
			var look: LookData = b.get_meta("look")
			var ach: AchievementData = Achievements.LIST.find(look.achievement)
			b.disabled = ach != null and not Achievements.is_done(look.achievement)
			if ach != null:
				b.tooltip_text = tr("ACH_LOOK_LOCKED") % tr(ach.display_name)
			elif _needs_buying(look):
				b.tooltip_text = tr("LOOK_FOR_SALE") % NumberFormat.group(look.price)
			else:
				b.tooltip_text = ""


func _needs_buying(look: LookData) -> bool:
	return LookSelect.for_sale(look) and not SaveManager.owned_look_ids().has(String(look.id))


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## 제목 띠, 오른쪽 선택지 칸, 아래 적용·닫기 버튼을 만든다. 왼쪽은 씬의 미리보기 무대 자리.
func _build() -> void:
	var banner: WeaponBanner = WeaponBanner.new()
	banner.title_key = "MENU_LOOK_TITLE"
	banner.show_basis = false
	panel.add_child(banner)
	panel.move_child(banner, 0)
	banner.take_label(currency_label)
	banner.refresh()
	var rule: HSeparator = SectionBox.divider()
	panel.add_child(rule)
	panel.move_child(rule, 1)
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	panel.move_child(body, 2)
	# 미리보기 자리(무대 노드가 이 영역 위에 서 있다). 위쪽에 무기 드롭다운.
	var preview: Control = Control.new()
	preview.custom_minimum_size = Vector2(200, 0)
	_weapon_pick.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_weapon_pick.offset_bottom = 24.0
	_weapon_pick.item_selected.connect(_on_weapon_picked)
	preview.add_child(_weapon_pick)
	_build_tabs(preview)
	body.add_child(preview)
	var options: VBoxContainer = VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 3)
	# 업적 외형이 늘어도 아래 버튼이 밀려나지 않게 선택지 칸은 세로로 스크롤한다.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	body.add_child(scroll)
	scroll.add_child(options)
	_options = scroll
	for slot in slot_titles.size():
		_choices.append([] as Array[Button])
	for slot in LookSelect.ORDER:
		var looks: Array[LookData] = LookSelect.of_slot(run.looks, slot as LookData.Slot)
		# 아직 외형이 없는 부위(망토 등)는 줄을 만들지 않는다.
		if looks.is_empty():
			continue
		# 묶음 사이 여백(첫 묶음 제외)으로 부위가 덩어리로 나뉘어 보이게.
		if options.get_child_count() > 0:
			var gap: Control = Control.new()
			gap.custom_minimum_size.y = 6.0
			options.add_child(gap)
		var title: Label = Label.new()
		title.text = slot_titles[slot]  # 키 그대로 두면 언어를 바꿀 때 자동 번역
		title.add_theme_color_override("font_color", slot_title_color)
		options.add_child(title)
		var flow: HFlowContainer = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 3)
		options.add_child(flow)
		var group: ButtonGroup = ButtonGroup.new()
		var buttons: Array[Button] = []
		for look in looks:
			var button: Button = _make_choice(look, group)
			flow.add_child(button)
			buttons.append(button)
		_choices[slot] = buttons
	# 강화 미리보기 줄은 왼쪽 미리보기 아래에 둔다(선택지 칸을 넓게).
	var preview_row: VBoxContainer = VBoxContainer.new()
	preview_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	preview_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	preview_row.alignment = BoxContainer.ALIGNMENT_END
	preview.add_child(preview_row)
	_preview_row = preview_row
	_build_preview_row(preview_row)
	_gear.run = run
	_gear.visible = false
	_gear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear.changed.connect(_update_preview)
	body.add_child(_gear)
	SectionBox.wrap(body)
	# 아래 버튼: 적용 · 닫기.
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	close_button.reparent(row)
	_apply_button.custom_minimum_size = close_button.custom_minimum_size
	row.add_child(_apply_button)
	row.move_child(_apply_button, 0)


## 강화 미리보기 줄: 0~15강 장식을 캐릭터에 입혀 본다(저장하지 않는다). 처음에는 고른 무기의 단계.
func _build_preview_row(options: VBoxContainer) -> void:
	var title: Label = Label.new()
	title.text = "LOOK_PREVIEW_TITLE"  # 키 그대로(자동 번역)
	title.add_theme_color_override("font_color", slot_title_color)
	options.add_child(title)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	options.add_child(row)
	var prev: Button = Button.new()
	prev.text = "<"
	var next: Button = Button.new()
	next.text = ">"
	for b: Button in [prev, next]:
		b.custom_minimum_size = Vector2(26, 22)
	_preview_label.custom_minimum_size = Vector2(70, 0)
	_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_label.add_theme_color_override("font_color", selected_border)
	prev.pressed.connect(_shift_preview.bind(-1))
	next.pressed.connect(_shift_preview.bind(1))
	row.add_child(prev)
	row.add_child(_preview_label)
	row.add_child(next)


## 미리보기 단계를 옮긴다(양 끝은 이어진다).
func _shift_preview(step: int) -> void:
	_preview_step = posmod(_preview_step + step, LevelTiers.STEPS.size() + 1)
	_update_preview()


func _reset_preview_step() -> void:
	_preview_step = LevelTiers.step(SaveManager.get_weapon_level(_pending_weapon))


## 고르는 중인 무기·외형·강화 단계로 무대를 다시 세우고, 적용 버튼을 켜고 끈다.
func _update_preview() -> void:
	# 장신구를 팔거나 조합하면 재화가 바뀐다.
	currency_label.text = tr("MENU_CURRENCY") % NumberFormat.group(SaveManager.get_currency())
	var level: int = 0 if _preview_step == 0 else LevelTiers.STEPS[_preview_step - 1]
	_preview_label.text = tr("LOOK_PREVIEW_LEVEL") % level
	stage.preview_level = level
	stage.weapon_override = _pending_weapon
	var worn: Array[LookData] = LookSelect.parts(run.looks, _pending)
	worn.append_array(_gear.pending_looks())
	stage.look_override = worn
	stage.use_look_override = true
	stage.rebuild()
	# 안 산 외형을 골랐으면 적용 버튼에 값을 보이고, 재화가 모자라면 끈다.
	var cost: int = LookSelect.cost(LookSelect.parts(run.looks, _pending), SaveManager.owned_look_ids())
	_apply_button.text = tr("LOOK_APPLY_COST") % NumberFormat.group(cost) if cost > 0 else "EQUIP_APPLY"
	_apply_button.disabled = not _is_changed() or cost > SaveManager.get_currency()


func _make_choice(look: LookData, group: ButtonGroup) -> Button:
	var button: Button = Button.new()
	button.text = look.display_name
	button.custom_minimum_size = choice_size
	button.toggle_mode = true
	button.button_group = group
	button.set_meta("look", look)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = selected_color
	style.border_color = selected_border
	style.set_border_width_all(2)
	style.set_content_margin_all(2)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("hover_pressed", style)
	button.pressed.connect(_on_chosen.bind(look))
	return button


func _on_chosen(look: LookData) -> void:
	_pending[LookSelect.KEYS[look.slot]] = String(look.id)
	_update_preview()


## 보유한 무기만 드롭다운에 넣고 고르는 중인 무기를 표시한다.
func _refresh_weapons() -> void:
	_weapon_pick.clear()
	_weapon_list.clear()
	var unlocked: Array = SaveManager.unlocked_weapon_ids()
	# 다른 창의 무기 드롭다운과 같은 계열 순서(검, 마검, 지팡이, 마도 홀, 활, 저격 석궁).
	for weapon in WeaponSelect.grouped(run.weapons):
		if WeaponSelect.is_unlocked(weapon, unlocked):
			_weapon_list.append(weapon)
			_weapon_pick.add_item(weapon.name_text())
			if weapon == _pending_weapon:
				_weapon_pick.select(_weapon_list.size() - 1)


## 무기를 고르면 그 무기의 강화 단계 외형을 미리 보여 준다(적용 전에는 장착이 바뀌지 않는다).
func _on_weapon_picked(index: int) -> void:
	if index < 0 or index >= _weapon_list.size():
		return
	_pending_weapon = _weapon_list[index]
	_reset_preview_step()
	_update_preview()


## 고른 것이 저장된 값과 다른가.
func _is_changed() -> bool:
	if _gear.is_changed():
		return true
	if _pending_weapon != RunManager.weapon():
		return true
	for slot in LookSelect.KEYS.size():
		var saved: LookData = LookSelect.pick(run.looks, slot as LookData.Slot, SaveManager.get_selected_look_id(slot as LookData.Slot))
		if LookSelect.pick(run.looks, slot as LookData.Slot, String(_pending.get(LookSelect.KEYS[slot], ""))) != saved:
			return true
	return false


## 고른 무기와 외형을 저장한다(바뀐 것만). 저장이 실패하면 저장된 값으로 되돌려 보여 준다.
func _apply() -> void:
	# 안 산 외형이 있으면 먼저 산다(모자라거나 저장 실패면 아무것도 바꾸지 않는다).
	if not SaveManager.tx.try_buy_looks(LookSelect.parts(run.looks, _pending)):
		return
	_gear.apply()
	if _pending_weapon != RunManager.weapon():
		SaveManager.set_selected_weapon(_pending_weapon)
	for slot in LookSelect.KEYS.size():
		var look: LookData = LookSelect.pick(run.looks, slot as LookData.Slot, String(_pending.get(LookSelect.KEYS[slot], "")))
		if look != null and look != LookSelect.pick(run.looks, slot as LookData.Slot, SaveManager.get_selected_look_id(slot as LookData.Slot)):
			SaveManager.set_selected_look(look)
	_pending = SaveManager.get_selected_look().duplicate()
	_pending_weapon = RunManager.weapon()
	_lock_choices()
	_refresh()
	_update_preview()


## 글자 번역과 고르는 중인 값 표시를 새로 한다.
func _refresh() -> void:
	currency_label.text = tr("MENU_CURRENCY") % NumberFormat.group(SaveManager.get_currency())
	_apply_button.text = "EQUIP_APPLY"
	_tab_look.text = "ACC_TAB_LOOK"
	_tab_gear.text = "ACC_TAB_GEAR"
	_refresh_weapons()
	for slot in _choices.size():
		var selected: LookData = LookSelect.pick(run.looks, slot as LookData.Slot, String(_pending.get(LookSelect.KEYS[slot], "")))
		for button: Button in _choices[slot]:
			var look: LookData = button.get_meta("look")
			# 안 산 판매 외형은 이름 옆에 값.
			button.text = tr("LOOK_PRICE_TAG") % [tr(look.display_name), NumberFormat.group(look.price)] if _needs_buying(look) else tr(look.display_name)
			button.set_pressed_no_signal(look == selected)


## 미리보기 칸 위쪽(무기 드롭다운 밑)에 외형 / 장신구 탭 버튼.
func _build_tabs(preview: Control) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = 30.0
	row.offset_bottom = 54.0
	row.add_theme_constant_override("separation", 4)
	var group: ButtonGroup = ButtonGroup.new()
	for tab: Button in [_tab_look, _tab_gear]:
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tab)
	ListTabs.style_buttons([_tab_look, _tab_gear], 12)
	_tab_look.pressed.connect(_show_tab.bind(0))
	_tab_gear.pressed.connect(_show_tab.bind(1))
	preview.add_child(row)


func _show_tab(index: int) -> void:
	_options.visible = index == 0
	_preview_row.visible = index == 0
	_gear.visible = index == 1
