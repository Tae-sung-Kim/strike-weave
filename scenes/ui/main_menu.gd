extends Control
# 책임: 메인 화면. 보유 재화, 무기 강화(SaveManager가 재화를 빼고 저장), 시작(RunManager가 아레나로 보냄)·종료.

## %d = 보유 재화.
@export var currency_format: String = "재화 %d"
## 강화할 무기. 무기 종류가 늘면 고르는 화면으로 바꾼다.
@export var weapon: WeaponData
## 순서: 무기 이름, 단계, 최대 단계, 지금 대미지, 다음 대미지, 비용.
@export var upgrade_format: String = "%s Lv %d/%d · 대미지 %d → %d · 비용 %d"
## 순서: 무기 이름, 최대 단계, 대미지.
@export var max_format: String = "%s Lv %d (최대) · 대미지 %d"

@onready var title: Label = $Title
@onready var currency_label: Label = $Currency
@onready var start_button: Button = $Buttons/Start
@onready var quit_button: Button = $Buttons/Quit
@onready var upgrade_label: Label = $Upgrade/Info
@onready var upgrade_button: Button = $Upgrade/Button


func _ready() -> void:
	# 게임 이름(가제)은 프로젝트 설정 한 곳에만 둔다.
	title.text = ProjectSettings.get_setting("application/config/name")
	start_button.pressed.connect(Events.run_start_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	_refresh()
	start_button.grab_focus()


func _refresh() -> void:
	var currency: int = SaveManager.get_currency()
	currency_label.text = currency_format % currency
	var level: int = SaveManager.get_weapon_level(weapon)
	var cost: int = WeaponUpgrade.cost(weapon, level)
	if cost < 0:
		upgrade_label.text = max_format % [weapon.display_name, level, WeaponUpgrade.damage(weapon, level)]
	else:
		upgrade_label.text = upgrade_format % [weapon.display_name, level, weapon.max_level, WeaponUpgrade.damage(weapon, level), WeaponUpgrade.damage(weapon, level + 1), cost]
	upgrade_button.disabled = not WeaponUpgrade.can_upgrade(currency, weapon, level)


func _on_upgrade_pressed() -> void:
	SaveManager.try_upgrade_weapon(weapon)
	_refresh()
