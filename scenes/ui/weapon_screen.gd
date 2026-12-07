class_name WeaponScreen
extends CanvasLayer
# 책임: 메인 화면의 무기 창. 무기 카드를 고르고(보기), 재화로 사거나 강화하고, 쓸 무기로 정한다(SaveManager가 재화를 빼고 저장). open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 무기 목록(run.weapons). 카드로 고른다.
@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
## 순서: 무기 이름, 단계, 최대 단계, 지금 대미지, 다음 대미지, 비용, 성공 확률(%), 하락 경고(drop_warning 또는 빈 글자).
@export var upgrade_format: String = "MENU_UPGRADE_INFO"
## 실패하면 한 단계 떨어지는 단계일 때 붙는 글자.
@export var drop_warning: String = "MENU_UPGRADE_DROP"
## 순서: 무기 이름, 근접·원거리 배율 줄(scale_format).
@export var locked_format: String = "WEAPON_LOCKED_INFO"
@export var scale_format: String = "WEAPON_SCALE"
@export var buy_format: String = "WEAPON_BUY"
@export var equip_text: String = "WEAPON_EQUIP"
@export var equipped_text: String = "WEAPON_EQUIPPED"
@export var locked_card: String = "WEAPON_CARD_LOCKED"
@export var equipped_card: String = "WEAPON_CARD_EQUIPPED"
@export var card_size: Vector2 = Vector2(100, 24)
@export var viewed_modulate: Color = Color(1.4, 1.3, 1.0)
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
## 지금 보고 있는 무기(카드로 고른 것).
var _viewed: WeaponData

@onready var currency_label: Label = $Root/Panel/Currency
@onready var upgrade_label: Label = $Root/Panel/Info
@onready var upgrade_button: Button = $Root/Panel/Upgrade
@onready var cards: HBoxContainer = $Root/Panel/Cards
@onready var equip_button: Button = $Root/Panel/Equip
@onready var upgrade_result: Label = $Root/Panel/Result
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	hide()
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	equip_button.pressed.connect(_on_equip_pressed)
	close_button.pressed.connect(close)


func open() -> void:
	upgrade_result.text = ""
	_viewed = WeaponSelect.pick(run.weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())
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
	var unlocked: Array = SaveManager.unlocked_weapon_ids()
	var weapon: WeaponData = _viewed
	_rebuild_cards(unlocked)
	var owned: bool = WeaponSelect.is_unlocked(weapon, unlocked)
	var level: int = SaveManager.get_weapon_level(weapon)
	var cost: int = WeaponUpgrade.cost(weapon, level)
	var scale_line: String = tr(scale_format) % [weapon.melee_scale, weapon.ranged_scale]
	if not owned:
		upgrade_label.text = tr(locked_format) % [tr(weapon.display_name), scale_line]
	elif cost < 0:
		upgrade_label.text = tr(max_format) % [tr(weapon.display_name), level, WeaponUpgrade.damage(weapon, level)] + "\n" + scale_line
	else:
		var rate: int = roundi(WeaponUpgrade.success_rate(weapon, level) * 100.0)
		var warn: String = tr(drop_warning) if level >= weapon.drop_from_level and rate < 100 else ""
		upgrade_label.text = tr(upgrade_format) % [tr(weapon.display_name), level, weapon.max_level, WeaponUpgrade.damage(weapon, level), WeaponUpgrade.damage(weapon, level + 1), cost, rate, warn] + "\n" + scale_line
	upgrade_button.disabled = not owned or not WeaponUpgrade.can_upgrade(currency, weapon, level)
	var selected: bool = owned and String(weapon.id) == String(_selected_weapon().id)
	if not owned:
		equip_button.text = tr(buy_format) % weapon.unlock_cost
		equip_button.disabled = not WeaponSelect.can_unlock(currency, weapon, unlocked)
	else:
		equip_button.text = tr(equipped_text) if selected else tr(equip_text)
		equip_button.disabled = selected


func _selected_weapon() -> WeaponData:
	return WeaponSelect.pick(run.weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())


## 무기 카드: 이름(쓰는 무기는 표시, 안 산 무기는 자물쇠 글자). 보고 있는 카드는 밝게.
func _rebuild_cards(unlocked: Array) -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	var current: WeaponData = _selected_weapon()
	for w in run.weapons:
		var button: Button = Button.new()
		button.custom_minimum_size = card_size
		var label: String = tr(w.display_name)
		if not WeaponSelect.is_unlocked(w, unlocked):
			label = tr(locked_card) % label
		elif w == current:
			label = tr(equipped_card) % label
		button.text = label
		button.clip_text = true
		if w == _viewed:
			button.modulate = viewed_modulate
		button.pressed.connect(_on_card_pressed.bind(w))
		cards.add_child(button)


func _on_card_pressed(w: WeaponData) -> void:
	_viewed = w
	upgrade_result.text = ""
	_refresh()


func _on_upgrade_pressed() -> void:
	_show_result(SaveManager.try_upgrade_weapon(_viewed))
	_refresh()


## 안 산 무기면 사고, 산 무기면 쓸 무기로 정한다.
func _on_equip_pressed() -> void:
	if WeaponSelect.is_unlocked(_viewed, SaveManager.unlocked_weapon_ids()):
		SaveManager.set_selected_weapon(_viewed)
	elif SaveManager.try_unlock_weapon(_viewed):
		SaveManager.set_selected_weapon(_viewed)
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
