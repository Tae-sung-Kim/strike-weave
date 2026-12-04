extends Control
# 책임: 메인 화면. 보유 재화, 무기 강화·스킬 해금(SaveManager가 재화를 빼고 저장), 시작(RunManager가 아레나로 보냄)·종료.
# 스킬 목록 줄은 코드로 만든다(색 네모 + 이름·태그 + 보유/해금 버튼).

## %d = 보유 재화.
@export var currency_format: String = "재화 %d"
## 강화할 무기. 무기 종류가 늘면 고르는 화면으로 바꾼다.
@export var weapon: WeaponData
## 순서: 무기 이름, 단계, 최대 단계, 지금 대미지, 다음 대미지, 비용.
@export_multiline var upgrade_format: String = "%s Lv %d/%d\n대미지 %d → %d · 비용 %d"
## 순서: 무기 이름, 최대 단계, 대미지.
@export_multiline var max_format: String = "%s Lv %d (최대)\n대미지 %d"
## 스킬 목록(run.skill_pool)을 보여 준다.
@export var run: RunData
## 순서: 이름, 태그.
@export var skill_format: String = "%s · %s"
@export var owned_text: String = "보유"
## %d = 비용.
@export var unlock_format: String = "%d 해금"
@export var skill_font_size: int = 12
## 제목이 위아래로 떠 있는 거리(px)와 한 번 오르내리는 시간.
@export var title_float: float = 3.0
@export var title_float_time: float = 1.6
@export var swatch_size: Vector2 = Vector2(8, 8)
## 해금 버튼 크기(줄 높이를 정한다).
@export var unlock_button_size: Vector2 = Vector2(64, 18)

@onready var title: Label = $Title
@onready var currency_label: Label = $Currency
@onready var start_button: Button = $Buttons/Start
@onready var quit_button: Button = $Buttons/Quit
@onready var settings_button: Button = $Buttons/Settings
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var upgrade_label: Label = $UpgradePanel/Upgrade/Info
@onready var upgrade_button: Button = $UpgradePanel/Upgrade/Button
@onready var skill_list: VBoxContainer = $SkillsPanel/Skills


func _ready() -> void:
	# 게임 이름(가제)은 프로젝트 설정 한 곳에만 둔다.
	title.text = ProjectSettings.get_setting("application/config/name")
	start_button.pressed.connect(Events.run_start_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	settings_button.pressed.connect(settings_menu.open)
	settings_menu.closed.connect(settings_button.grab_focus)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	_refresh()
	start_button.grab_focus()
	_float_title()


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
	_build_skill_rows(currency)


## 헤더(첫 자식)는 두고 줄을 다시 만든다.
func _build_skill_rows(currency: int) -> void:
	for i in range(skill_list.get_child_count() - 1, 0, -1):
		var old: Node = skill_list.get_child(i)
		skill_list.remove_child(old)
		old.queue_free()
	var ids: Array = SaveManager.unlocked_skill_ids()
	for skill in run.skill_pool:
		if skill != null:
			skill_list.add_child(_make_skill_row(skill, currency, ids))


func _make_skill_row(skill: SkillData, currency: int, ids: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = swatch_size
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = skill.effect_color
	row.add_child(swatch)
	var label: Label = Label.new()
	label.text = skill_format % [skill.display_name, " ".join(skill.tags)]
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", skill_font_size)
	row.add_child(label)
	if SkillUnlock.is_unlocked(skill, ids):
		var owned: Label = Label.new()
		owned.text = owned_text
		owned.add_theme_font_size_override("font_size", skill_font_size)
		row.add_child(owned)
	else:
		var button: Button = Button.new()
		button.text = unlock_format % skill.unlock_cost
		button.custom_minimum_size = unlock_button_size
		button.add_theme_font_size_override("font_size", skill_font_size)
		button.disabled = not SkillUnlock.can_unlock(currency, skill, ids)
		button.pressed.connect(_on_unlock_pressed.bind(skill))
		row.add_child(button)
	return row


func _on_unlock_pressed(skill: SkillData) -> void:
	SaveManager.try_unlock_skill(skill)
	_refresh()


func _on_upgrade_pressed() -> void:
	SaveManager.try_upgrade_weapon(weapon)
	_refresh()


func _float_title() -> void:
	var base: float = title.position.y
	var tween: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(title, "position:y", base - title_float, title_float_time)
	tween.tween_property(title, "position:y", base, title_float_time)
