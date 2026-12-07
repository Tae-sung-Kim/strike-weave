extends Control
# 책임: 메인 화면. 보유 재화, 시작(RunManager가 아레나로 보냄)·종료, 무기·스킬·설정 창 열기.
# 무기 강화는 WeaponScreen, 스킬 해금·조합은 SkillScreen이 맡는다(각자 SaveManager로 재화를 쓰고 저장).

## 글자는 번역 키(translations/strings.csv). %d = 보유 재화.
@export var currency_format: String = "MENU_CURRENCY"
## 제목이 위아래로 떠 있는 거리(px)와 한 번 오르내리는 시간.
@export var title_float: float = 3.0
@export var title_float_time: float = 1.6

@onready var title: Label = $Title
@onready var currency_label: Label = $Currency
@onready var start_button: Button = $Buttons/Start
@onready var weapon_button: Button = $Buttons/Weapon
@onready var skills_button: Button = $Buttons/Skills
@onready var settings_button: Button = $Buttons/Settings
@onready var quit_button: Button = $Buttons/Quit
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var weapon_screen: WeaponScreen = $WeaponScreen
@onready var skill_screen: SkillScreen = $SkillScreen


func _ready() -> void:
	# 게임 이름(가제)은 프로젝트 설정 한 곳에만 둔다.
	title.text = ProjectSettings.get_setting("application/config/name")
	start_button.pressed.connect(Events.run_start_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	_link(weapon_button, weapon_screen.open, weapon_screen.closed)
	_link(skills_button, skill_screen.open, skill_screen.closed)
	_link(settings_button, settings_menu.open, settings_menu.closed)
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


func _float_title() -> void:
	var base: float = title.position.y
	var tween: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(title, "position:y", base - title_float, title_float_time)
	tween.tween_property(title, "position:y", base, title_float_time)
