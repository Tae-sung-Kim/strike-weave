class_name LookScreen
extends CanvasLayer
# 책임: 메인 화면의 외형 창. 왼쪽에 지금 쓰는 무기를 든 캐릭터 미리보기, 오른쪽에 부위(성별·머리·장식)별 선택지.
# 고르면 바로 저장하고 미리보기를 다시 세운다. open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

@export var run: RunData
## 부위 제목 번역 키(LookData.Slot 순서).
@export var slot_titles: Array[String] = ["LOOK_SLOT_GENDER", "LOOK_SLOT_HAIR", "LOOK_SLOT_ACCESSORY"]
@export var choice_size: Vector2 = Vector2(64, 22)
@export var selected_color: Color = Color(0.3, 0.26, 0.12)
@export var selected_border: Color = Color(1, 0.86, 0.5)
@export var slot_title_color: Color = Color(1, 0.86, 0.5)

## 부위마다 선택지 버튼(LookData.Slot 순서).
var _choices: Array[Array] = []
## 강화 미리보기 단계 번호(0 = 장식 없음, 1~7 = LevelTiers.STEPS 순서)와 그 글자.
var _preview_step: int = 0
var _preview_label: Label = Label.new()
## 지금 쓰는 무기를 고르는 드롭다운(보유한 무기만). 고르면 장착 무기가 바뀐다.
var _weapon_pick: OptionButton = OptionButton.new()
var _weapon_list: Array[WeaponData] = []

@onready var panel: VBoxContainer = $Root/Panel
@onready var currency_label: Label = $Root/Panel/Currency
@onready var close_button: Button = $Root/Panel/Close
@onready var stage: MenuStage = $Root/Stage


func _ready() -> void:
	hide()
	close_button.pressed.connect(close)
	_build()


func open() -> void:
	_refresh()
	_reset_preview_step()
	show()
	_apply_preview()
	if not _choices.is_empty() and not _choices[0].is_empty():
		(_choices[0][0] as Button).grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## 제목 띠, 오른쪽 선택지 칸을 만든다. 왼쪽은 씬의 미리보기 무대 자리.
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
	# 미리보기 자리(무대 노드가 이 영역 위에 서 있다).
	var preview: Control = Control.new()
	preview.custom_minimum_size = Vector2(200, 0)
	_weapon_pick.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_weapon_pick.offset_bottom = 24.0
	_weapon_pick.item_selected.connect(_on_weapon_picked)
	preview.add_child(_weapon_pick)
	body.add_child(preview)
	var options: VBoxContainer = VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 6)
	body.add_child(options)
	for slot in slot_titles.size():
		var title: Label = Label.new()
		title.text = tr(slot_titles[slot])
		title.add_theme_color_override("font_color", slot_title_color)
		options.add_child(title)
		var flow: HFlowContainer = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 4)
		options.add_child(flow)
		var group: ButtonGroup = ButtonGroup.new()
		var buttons: Array[Button] = []
		for look in LookSelect.of_slot(run.looks, slot as LookData.Slot):
			var button: Button = _make_choice(look, group)
			flow.add_child(button)
			buttons.append(button)
		_choices.append(buttons)
	_build_preview_row(options)
	SectionBox.wrap(body)


## 강화 미리보기 줄: 0~15강 장식을 캐릭터에 입혀 본다(저장하지 않는다). 처음에는 지금 무기의 단계.
func _build_preview_row(options: VBoxContainer) -> void:
	var title: Label = Label.new()
	title.text = tr("LOOK_PREVIEW_TITLE")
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
	_apply_preview()


func _apply_preview() -> void:
	var level: int = 0 if _preview_step == 0 else LevelTiers.STEPS[_preview_step - 1]
	_preview_label.text = tr("LOOK_PREVIEW_LEVEL") % level
	stage.preview_level = level
	stage.rebuild()

func _make_choice(look: LookData, group: ButtonGroup) -> Button:
	var button: Button = Button.new()
	button.text = look.display_name
	button.custom_minimum_size = choice_size
	button.toggle_mode = true
	button.button_group = group
	button.set_meta("look", look)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = selected_color
	style.border_color = selected_border
	style.set_border_width_all(2)
	style.set_content_margin_all(2)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("hover_pressed", style)
	button.pressed.connect(_on_chosen.bind(look))
	return button


func _on_chosen(look: LookData) -> void:
	SaveManager.set_selected_look(look)
	stage.rebuild()


## 글자 번역과 지금 고른 값 표시를 새로 한다.
func _refresh() -> void:
	currency_label.text = tr("MENU_CURRENCY") % NumberFormat.group(SaveManager.get_currency())
	_refresh_weapons()
	for slot in _choices.size():
		var selected: LookData = LookSelect.pick(run.looks, slot as LookData.Slot, SaveManager.get_selected_look_id(slot as LookData.Slot))
		for button: Button in _choices[slot]:
			var look: LookData = button.get_meta("look")
			button.text = tr(look.display_name)
			button.set_pressed_no_signal(look == selected)


## 보유한 무기만 드롭다운에 넣고 지금 장착한 무기를 고른다.
func _refresh_weapons() -> void:
	_weapon_pick.clear()
	_weapon_list.clear()
	var unlocked: Array = SaveManager.unlocked_weapon_ids()
	var current: WeaponData = RunManager.weapon()
	for weapon in run.weapons:
		if WeaponSelect.is_unlocked(weapon, unlocked):
			_weapon_list.append(weapon)
			_weapon_pick.add_item(weapon.name_text())
			if weapon == current:
				_weapon_pick.select(_weapon_list.size() - 1)


## 무기를 고르면 장착 무기가 바뀌고(무기 창의 장착과 같은 저장), 그 무기의 강화 단계 외형을 미리 보여 준다.
func _on_weapon_picked(index: int) -> void:
	if index < 0 or index >= _weapon_list.size():
		return
	if not SaveManager.set_selected_weapon(_weapon_list[index]):
		_refresh_weapons()
		return
	_reset_preview_step()
	_apply_preview()


func _reset_preview_step() -> void:
	_preview_step = LevelTiers.step(SaveManager.get_weapon_level(RunManager.weapon()))
