extends Control
# 책임: 메인 화면. 보유 재화, 무기 강화·스킬 해금(SaveManager가 재화를 빼고 저장), 시작(RunManager가 아레나로 보냄)·종료.
# 스킬 목록 줄은 코드로 만든다(색 네모 + 이름·태그 + 보유/해금 버튼).

## 글자는 모두 번역 키(translations/strings.csv). %d = 보유 재화.
@export var currency_format: String = "MENU_CURRENCY"
## 강화할 무기. 무기 종류가 늘면 고르는 화면으로 바꾼다.
@export var weapon: WeaponData
## 순서: 무기 이름, 단계, 최대 단계, 지금 대미지, 다음 대미지, 비용, 성공 확률(%), 하락 경고(drop_warning 또는 빈 글자).
@export var upgrade_format: String = "MENU_UPGRADE_INFO"
## 실패하면 한 단계 떨어지는 단계일 때 붙는 글자.
@export var drop_warning: String = "MENU_UPGRADE_DROP"
## 순서: 무기 이름, 최대 단계, 대미지.
@export var max_format: String = "MENU_UPGRADE_MAX"
## 스킬 목록(run.skill_pool)을 보여 준다.
@export var run: RunData
## 순서: 이름, 태그.
@export var skill_format: String = "%s · %s"
@export var owned_text: String = "MENU_OWNED"
## %d = 비용.
@export var unlock_format: String = "MENU_UNLOCK"
@export var skill_font_size: int = 12
## 제목이 위아래로 떠 있는 거리(px)와 한 번 오르내리는 시간.
@export var title_float: float = 3.0
@export var title_float_time: float = 1.6
@export var swatch_size: Vector2 = Vector2(8, 8)
## 해금 버튼 크기(줄 높이를 정한다).
@export var unlock_button_size: Vector2 = Vector2(64, 18)
## 강화 결과 글자와 색(성공, 실패, 하락), 튀어나오는 크기·시간.
@export var success_text: String = "UPGRADE_SUCCESS"
@export var fail_text: String = "UPGRADE_FAIL"
@export var drop_text: String = "UPGRADE_DROP"
@export var success_color: Color = Color(1.0, 0.85, 0.3)
@export var fail_color: Color = Color(0.75, 0.75, 0.8)
@export var drop_color: Color = Color(1.0, 0.4, 0.4)
@export var result_pop_scale: float = 1.4
@export var result_pop_time: float = 0.2

var _result_tween: Tween

@onready var title: Label = $Title
@onready var currency_label: Label = $Currency
@onready var start_button: Button = $Buttons/Start
@onready var quit_button: Button = $Buttons/Quit
@onready var settings_button: Button = $Buttons/Settings
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var upgrade_label: Label = $UpgradePanel/Upgrade/Info
@onready var upgrade_button: Button = $UpgradePanel/Upgrade/Button
@onready var upgrade_result: Label = $UpgradePanel/Upgrade/Result
@onready var skill_list: VBoxContainer = $SkillsPanel/Skills


func _ready() -> void:
	# 게임 이름(가제)은 프로젝트 설정 한 곳에만 둔다.
	title.text = ProjectSettings.get_setting("application/config/name")
	start_button.pressed.connect(Events.run_start_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	settings_button.pressed.connect(settings_menu.open)
	settings_menu.closed.connect(settings_button.grab_focus)
	# 언어가 바뀌었을 수 있어 코드로 만든 글자를 다시 쓴다.
	settings_menu.closed.connect(_refresh)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	_refresh()
	start_button.grab_focus()
	_float_title()


func _refresh() -> void:
	var currency: int = SaveManager.get_currency()
	currency_label.text = tr(currency_format) % currency
	var level: int = SaveManager.get_weapon_level(weapon)
	var cost: int = WeaponUpgrade.cost(weapon, level)
	if cost < 0:
		upgrade_label.text = tr(max_format) % [tr(weapon.display_name), level, WeaponUpgrade.damage(weapon, level)]
	else:
		var rate: int = roundi(WeaponUpgrade.success_rate(weapon, level) * 100.0)
		var warn: String = tr(drop_warning) if level >= weapon.drop_from_level and rate < 100 else ""
		upgrade_label.text = tr(upgrade_format) % [tr(weapon.display_name), level, weapon.max_level, WeaponUpgrade.damage(weapon, level), WeaponUpgrade.damage(weapon, level + 1), cost, rate, warn]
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
	swatch.color = skill.color()
	row.add_child(swatch)
	var label: Label = Label.new()
	label.text = skill_format % [skill.title(), skill.tag_text(" ")]
	# 영어처럼 긴 언어에서도 패널을 넘지 않게 끝을 … 으로 자른다(버튼 자리를 지킨다).
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", skill_font_size)
	row.add_child(label)
	if SkillUnlock.is_unlocked(skill, ids):
		var owned: Label = Label.new()
		owned.text = tr(owned_text)
		owned.add_theme_font_size_override("font_size", skill_font_size)
		row.add_child(owned)
	else:
		var button: Button = Button.new()
		button.text = tr(unlock_format) % skill.unlock_cost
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
	_show_result(SaveManager.try_upgrade_weapon(weapon))
	_refresh()


func _float_title() -> void:
	var base: float = title.position.y
	var tween: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(title, "position:y", base - title_float, title_float_time)
	tween.tween_property(title, "position:y", base, title_float_time)


## 강화 결과 글자가 크게 튀어나왔다 제자리로 줄어든다.
func _show_result(result: WeaponUpgrade.Result) -> void:
	match result:
		WeaponUpgrade.Result.SUCCESS:
			upgrade_result.text = tr(success_text)
			upgrade_result.modulate = success_color
		WeaponUpgrade.Result.FAIL:
			upgrade_result.text = tr(fail_text)
			upgrade_result.modulate = fail_color
		WeaponUpgrade.Result.DROP:
			upgrade_result.text = tr(drop_text)
			upgrade_result.modulate = drop_color
		_:
			return
	if _result_tween != null and _result_tween.is_valid():
		_result_tween.kill()
	upgrade_result.pivot_offset = Vector2(0.0, upgrade_result.size.y / 2.0)
	upgrade_result.scale = Vector2.ONE * result_pop_scale
	_result_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_result_tween.tween_property(upgrade_result, "scale", Vector2.ONE, result_pop_time)
