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
	start_button.pressed.connect(Events.run_start_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	_link(weapon_button, weapon_screen.open, weapon_screen.closed)
	_link(skills_button, skill_screen.open, skill_screen.closed)
	_link(equip_button, equip_screen.open, equip_screen.closed)
	_link(rune_button, rune_screen.open, rune_screen.closed)
	_link(settings_button, settings_menu.open, settings_menu.closed)
	tier_prev.pressed.connect(_change_tier.bind(-1))
	tier_next.pressed.connect(_change_tier.bind(1))
	mode_prev.pressed.connect(_change_mode.bind(-1))
	mode_next.pressed.connect(_change_mode.bind(1))
	_refresh()
	start_button.grab_focus()
	_float_title()


## 버튼으로 창을 열고, 닫히면 그 버튼으로 포커스를 돌리고 재화 글자를 다시 쓴다(언어도 바뀌었을 수 있다).
func _link(button: Button, open: Callable, closed: Signal) -> void:
	button.pressed.connect(open)
	closed.connect(button.grab_focus)
	closed.connect(_refresh)


func _refresh() -> void:
	currency_label.text = tr(currency_format) % SaveManager.get_currency()
	_refresh_tier()
	_refresh_mode()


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
	_link_focus()


## 모드는 저장하지 않는다(RunManager가 이번 실행 동안만 기억). 목록 끝에서 멈춘다.
func _change_mode(step: int) -> void:
	RunManager.selected_mode = clampi(RunManager.selected_mode + step, 0, RunManager.MODES.size() - 1)
	_refresh_mode()


func _refresh_mode() -> void:
	mode_label.text = tr(RunManager.mode().display_name)
	mode_prev.disabled = RunManager.selected_mode <= 0
	mode_next.disabled = RunManager.selected_mode >= RunManager.MODES.size() - 1
	_link_focus()


## 방향키 이동: 줄(시작 / 모드 / 난이도 / 준비 메뉴 / 설정·종료)마다 켜진 버튼만 이어서 위아래는 같은 칸 위치로, 좌우는 줄 안에서 움직인다.
func _link_focus() -> void:
	var rows: Array = []
	for row in [[start_button], [mode_prev, mode_next], [tier_prev, tier_next], [weapon_button, equip_button, rune_button, skills_button], [settings_button, quit_button]]:
		var live: Array = row.filter(func(b: Button) -> bool: return not b.disabled)
		if not live.is_empty():
			rows.append(live)
	for r in rows.size():
		for i in rows[r].size():
			var b: Button = rows[r][i]
			var up: Array = rows[maxi(r - 1, 0)]
			var down: Array = rows[mini(r + 1, rows.size() - 1)]
			b.focus_neighbor_top = (up[mini(i, up.size() - 1)] as Button).get_path()
			b.focus_neighbor_bottom = (down[mini(i, down.size() - 1)] as Button).get_path()
			b.focus_neighbor_left = (rows[r][maxi(i - 1, 0)] as Button).get_path()
			b.focus_neighbor_right = (rows[r][mini(i + 1, rows[r].size() - 1)] as Button).get_path()
