class_name WeaponScreen
extends CanvasLayer
# 책임: 메인 화면의 무기 창. 재화로 무기를 강화한다(SaveManager가 재화를 빼고 저장). open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 강화할 무기. 무기 종류가 늘면 고르는 화면으로 바꾼다.
@export var weapon: WeaponData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
## 순서: 무기 이름, 단계, 최대 단계, 지금 대미지, 다음 대미지, 비용, 성공 확률(%), 하락 경고(drop_warning 또는 빈 글자).
@export var upgrade_format: String = "MENU_UPGRADE_INFO"
## 실패하면 한 단계 떨어지는 단계일 때 붙는 글자.
@export var drop_warning: String = "MENU_UPGRADE_DROP"
## 순서: 무기 이름, 최대 단계, 대미지.
@export var max_format: String = "MENU_UPGRADE_MAX"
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

@onready var currency_label: Label = $Root/Panel/Currency
@onready var upgrade_label: Label = $Root/Panel/Info
@onready var upgrade_button: Button = $Root/Panel/Upgrade
@onready var upgrade_result: Label = $Root/Panel/Result
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	hide()
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	close_button.pressed.connect(close)


func open() -> void:
	upgrade_result.text = ""
	_refresh()
	show()
	upgrade_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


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


func _on_upgrade_pressed() -> void:
	_show_result(SaveManager.try_upgrade_weapon(weapon))
	_refresh()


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
