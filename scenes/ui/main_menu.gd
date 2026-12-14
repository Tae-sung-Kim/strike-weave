class_name MainMenu
extends Control
# 책임: 메인 화면. 보유 재화, 시작(RunManager가 아레나로 보냄)·종료, 모드·난이도 고르기, 무기·스킬·장착·룬·설정 창 열기.
# 무기 강화는 WeaponScreen, 스킬 해금·조합은 SkillScreen이 맡는다(각자 SaveManager로 재화를 쓰고 저장).

## 글자는 번역 키(translations/strings.csv). %d = 보유 재화.
@export var currency_format: String = "MENU_CURRENCY"
## 제목이 위아래로 떠 있는 거리(px)와 한 번 오르내리는 시간.
@export var title_float: float = 3.0
@export var title_float_time: float = 1.6
## 도전 단계 글자(번역 키). 순서: 단계 번호(1부터), 적 강해지는 %.
@export var tier_format: String = "TIER_LABEL"
@export var tier_base_text: String = "TIER_BASE"
@export var tier_run: RunData = preload("res://data/waves/run_default.tres")

@onready var title: Label = $Title
@onready var currency_label: Label = $Currency
@onready var start_button: Button = $Buttons/Start
@onready var weapon_button: Button = $Buttons/Weapon
@onready var skills_button: Button = $Buttons/Skills
@onready var equip_button: Button = $Buttons/Equip
@onready var rune_button: Button = $Buttons/Rune
@onready var tier_prev: Button = $Buttons/TierPrev
@onready var tier_next: Button = $Buttons/TierNext
@onready var tier_label: Label = $Buttons/TierLabel
@onready var mode_prev: Button = $Buttons/ModePrev
@onready var mode_next: Button = $Buttons/ModeNext
@onready var mode_label: Label = $Buttons/ModeLabel
@onready var look_prev: Button = $Buttons/LookPrev
@onready var look_next: Button = $Buttons/LookNext
@onready var look_label: Label = $Buttons/LookLabel
@onready var stage: MenuStage = $Stage

var _mode_focus: Button
var _tier_focus: Button
## 외형 줄(성별·머리·장식 순서)의 화살표·글자·키보드용 버튼. 첫 칸은 씬 노드, 나머지는 복제.
var _look_prevs: Array[Button] = []
var _look_nexts: Array[Button] = []
var _look_labels: Array[Label] = []
var _look_focus: Array[Button] = []
var _stage_ready: bool = false
@onready var settings_button: Button = $Buttons/Settings
@onready var quit_button: Button = $Buttons/Quit
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var weapon_screen: WeaponScreen = $WeaponScreen
@onready var skill_screen: SkillScreen = $SkillScreen
@onready var equip_screen: EquipScreen = $EquipScreen
@onready var rune_screen: RuneScreen = $RuneScreen


func _ready() -> void:
	# 게임 이름(가제)은 프로젝트 설정 한 곳에만 둔다.
	title.text = ProjectSettings.get_setting("application/config/name")
	var version: Label = Label.new()
	version.text = tr("MENU_VERSION") % ProjectSettings.get_setting("application/config/version")
	version.add_theme_font_size_override("font_size", 9)
	version.modulate = Color(1, 1, 1, 0.5)
	version.position = Vector2(8, 344)
	add_child(version)
	# 모드·난이도 줄은 키보드로 잡을 투명 버튼 하나씩(좌우 키 = 값 바꾸기). 화살표 버튼은 마우스용이라 포커스를 받지 않는다.
	_mode_focus = _make_row_focus(mode_label, _change_mode)
	_tier_focus = _make_row_focus(tier_label, _change_tier)
	_build_look_row()
	start_button.pressed.connect(Events.run_start_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	_link(weapon_button, weapon_screen.open, weapon_screen.closed)
	_link(skills_button, skill_screen.open, skill_screen.closed)
	_link(equip_button, equip_screen.open, equip_screen.closed)
	_link(rune_button, rune_screen.open, rune_screen.closed)
	_link(settings_button, settings_menu.open, settings_menu.closed)
	tier_prev.pressed.connect(_change_tier.bind(-1))
	tier_next.pressed.connect(_change_tier.bind(1))
	mode_prev.focus_mode = Control.FOCUS_NONE
	mode_next.focus_mode = Control.FOCUS_NONE
	tier_prev.focus_mode = Control.FOCUS_NONE
	tier_next.focus_mode = Control.FOCUS_NONE
	mode_prev.pressed.connect(_change_mode.bind(-1))
	mode_next.pressed.connect(_change_mode.bind(1))
	_refresh()
	start_button.grab_focus()
	_link_focus()
	_float_title()


## 버튼으로 창을 열고, 닫히면 그 버튼으로 포커스를 돌리고 재화 글자를 다시 쓴다(언어도 바뀌었을 수 있다).
func _link(button: Button, open: Callable, closed: Signal) -> void:
	button.pressed.connect(open)
	closed.connect(button.grab_focus)
	closed.connect(_refresh)


func _refresh() -> void:
	currency_label.text = tr(currency_format) % NumberFormat.group(SaveManager.get_currency())
	_refresh_tier()
	_refresh_mode()
	_refresh_look()
	# 무기·외형이 바뀌었을 수 있어 무대의 캐릭터를 다시 세운다(처음 한 번은 무대가 이미 세웠다).
	if _stage_ready:
		stage.rebuild()
	_stage_ready = true


func _float_title() -> void:
	var base: float = title.position.y
	var tween: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(title, "position:y", base - title_float, title_float_time)
	tween.tween_property(title, "position:y", base, title_float_time)


func _change_tier(step: int) -> void:
	SaveManager.set_selected_tier(SaveManager.get_selected_tier() + step)
	SaveManager.save()
	_refresh_tier()


## 열린 단계 안에서만 고른다. 첫 단계는 "기본", 그 위는 "도전 N단계 (적 +n%)".
func _refresh_tier() -> void:
	var tier: int = SaveManager.get_selected_tier()
	var bonus: int = roundi(tier_run.difficulties[tier].power_bonus * 100.0) if tier < tier_run.difficulties.size() else 0
	tier_label.text = tr(tier_base_text) if tier == 0 else tr(tier_format) % [tier, bonus]
	tier_prev.disabled = tier <= 0
	tier_next.disabled = tier >= SaveManager.get_unlocked_tier()


## 모드는 저장하지 않는다(RunManager가 이번 실행 동안만 기억). 목록 끝에서 멈춘다.
func _change_mode(step: int) -> void:
	var next: int = RunManager.selected_mode + step
	if next < 0 or next >= RunManager.MODES.size() or not RunManager.mode_unlocked(next):
		return
	RunManager.selected_mode = next
	_refresh_mode()


func _refresh_mode() -> void:
	mode_label.text = tr(RunManager.mode().display_name)
	mode_prev.disabled = RunManager.selected_mode <= 0
	var next: int = RunManager.selected_mode + 1
	mode_next.disabled = next >= RunManager.MODES.size() or not RunManager.mode_unlocked(next)


## 방향키 이동: 줄(시작 / 모드 / 난이도 / 준비 메뉴 / 설정·종료)마다 한 칸씩 위아래로, 준비 메뉴·설정 줄은 좌우로 움직인다. 끝에서 반대편 끝으로 이어진다(순환). 모드·난이도 줄은 좌우 키가 값을 바꾼다.
func _link_focus() -> void:
	var rows: Array = []
	for row in [[start_button], [_mode_focus], [_tier_focus], _look_focus, [weapon_button, equip_button, skills_button, rune_button], [settings_button, quit_button]]:
		var live: Array = row.filter(func(b: Button) -> bool: return not b.disabled)
		if not live.is_empty():
			rows.append(live)
	for r in rows.size():
		for i in rows[r].size():
			var b: Button = rows[r][i]
			var up: Array = rows[posmod(r - 1, rows.size())]
			var down: Array = rows[posmod(r + 1, rows.size())]
			b.focus_neighbor_top = (up[mini(i, up.size() - 1)] as Button).get_path()
			b.focus_neighbor_bottom = (down[mini(i, down.size() - 1)] as Button).get_path()
			b.focus_neighbor_left = (rows[r][posmod(i - 1, rows[r].size())] as Button).get_path()
			b.focus_neighbor_right = (rows[r][posmod(i + 1, rows[r].size())] as Button).get_path()


## label 자리에 겹치는 투명 버튼. 좌우 키를 받으면 step(-1/+1)을 부른다(마우스는 통과).
func _make_row_focus(label: Label, step: Callable) -> Button:
	var button: Button = Button.new()
	button.flat = true
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.position = label.position
	button.size = label.size
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left"):
			step.call(-1)
			button.accept_event()
		elif event.is_action_pressed("ui_right"):
			step.call(1)
			button.accept_event())
	label.get_parent().add_child(button)
	return button

## 외형 줄 만들기: 첫 칸(성별)은 씬의 노드를 쓰고 머리·장식 칸은 복제해 오른쪽에 붙인다. 키보드는 칸마다 투명 버튼(좌우 = 칸 이동, 확인 = 다음 값).
func _build_look_row() -> void:
	for slot in LookSelect.KEYS.size():
		var prev: Button = look_prev
		var next: Button = look_next
		var label: Label = look_label
		if slot > 0:
			prev = look_prev.duplicate()
			next = look_next.duplicate()
			label = look_label.duplicate()
			for node: Control in [prev, label, next]:
				node.position.x += 100.0 * slot
				look_prev.get_parent().add_child(node)
		_look_prevs.append(prev)
		_look_nexts.append(next)
		_look_labels.append(label)
		prev.pressed.connect(_change_look.bind(slot, -1))
		next.pressed.connect(_change_look.bind(slot, 1))
		prev.focus_mode = Control.FOCUS_NONE
		next.focus_mode = Control.FOCUS_NONE
		_look_focus.append(_make_cycle_focus(label, _change_look.bind(slot)))


## label 자리에 겹치는 투명 버튼. 확인 키를 받으면 step(+1)을 부른다(좌우 키는 포커스 이동에 쓴다).
func _make_cycle_focus(label: Label, step: Callable) -> Button:
	var button: Button = Button.new()
	button.flat = true
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.position = label.position
	button.size = label.size
	button.pressed.connect(func() -> void: step.call(1))
	label.get_parent().add_child(button)
	return button


## 부위(slot)의 외형을 step(-1/+1)만큼 바꾼다(끝에서 반대편으로 이어진다). 고르면 바로 저장한다.
func _change_look(slot: int, step: int) -> void:
	var next: LookData = LookSelect.shifted(tier_run.looks, slot as LookData.Slot, SaveManager.get_selected_look_id(slot as LookData.Slot), step)
	if next == null:
		return
	SaveManager.set_selected_look(next)
	_refresh_look()
	stage.rebuild()


func _refresh_look() -> void:
	for slot in _look_labels.size():
		var look: LookData = LookSelect.pick(tier_run.looks, slot as LookData.Slot, SaveManager.get_selected_look_id(slot as LookData.Slot))
		_look_labels[slot].text = tr(look.display_name) if look != null else ""
		var enabled: bool = LookSelect.of_slot(tier_run.looks, slot as LookData.Slot).size() > 1
		_look_prevs[slot].disabled = not enabled
		_look_nexts[slot].disabled = not enabled
