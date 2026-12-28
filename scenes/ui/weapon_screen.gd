class_name WeaponScreen
extends CanvasLayer
# 책임: 메인 화면의 무기 창. 무기 카드를 고르고(보기), 재화로 사거나 강화하고, 쓸 무기로 정한다(SaveManager가 재화를 빼고 저장). open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 무기 목록(run.weapons). 카드로 고른다.
@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
@export var buy_format: String = "WEAPON_BUY"
@export var fuse_format: String = "WEAPON_FUSE"
@export var equip_text: String = "WEAPON_EQUIP"
@export var equipped_text: String = "WEAPON_EQUIPPED"
@export var locked_card: String = "WEAPON_CARD_LOCKED"
@export var equipped_card: String = "WEAPON_CARD_EQUIPPED"
## 잠긴 무기 카드 글자 크기(영어 "(locked)"가 잘리지 않게 작게).
@export var locked_font_size: int = 10
@export var card_size: Vector2 = Vector2(0, 22)
@export var name_color: Color = Color(1, 0.86, 0.5)
@export var dim_color: Color = Color(0.6, 0.62, 0.7)
@export var viewed_bg: Color = Color(0.25, 0.3, 0.5)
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

@onready var currency_label: Label = $Root/Panel/Header/Currency
@onready var upgrade_button: Button = $Root/Panel/Buttons/Upgrade
@onready var cards: GridContainer = $Root/Panel/Cards
@onready var detail: WeaponDetail = $Root/Panel/Detail
@onready var equip_button: Button = $Root/Panel/Buttons/Equip
@onready var upgrade_result: Label = $Root/Panel/Result
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	UiSkin.frame($Root/Back)
	hide()
	detail.run = run
	# 닫기는 강화·장착 버튼 줄 오른쪽에 둬서 세로 공간을 아낀다(단계 보너스 목록이 길어져도 덜 가려지게).
	close_button.reparent($Root/Panel/Buttons)
	close_button.custom_minimum_size = Vector2(72, 26)
	var header: Node = $Root/Panel/Header
	header.hide()
	var banner: WeaponBanner = WeaponBanner.new()
	banner.title_key = "MENU_UPGRADE_HEADER"
	banner.show_basis = false
	$Root/Panel.add_child(banner)
	$Root/Panel.move_child(banner, 0)
	banner.take_label(currency_label)
	banner.refresh()
	var rule: HSeparator = SectionBox.divider()
	$Root/Panel.add_child(rule)
	$Root/Panel.move_child(rule, 1)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	equip_button.pressed.connect(_on_equip_pressed)
	close_button.pressed.connect(close)


func open() -> void:
	upgrade_result.text = ""
	upgrade_result.hide()
	_viewed = WeaponSelect.pick(run.weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())
	_refresh()
	show()
	upgrade_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		if visible:
			_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## 목록을 다시 그린다. 포커스가 다시 만든 버튼에 있었으면 같은 자리 버튼으로 돌려준다(UiFocus).
func _refresh() -> void:
	UiFocus.redraw($Root, _redraw, close_button)


func _redraw() -> void:
	var currency: int = SaveManager.get_currency()
	currency_label.text = tr(currency_format) % NumberFormat.group(currency)
	var unlocked: Array = SaveManager.unlocked_weapon_ids()
	var weapon: WeaponData = _viewed
	_rebuild_cards(unlocked)
	var owned: bool = WeaponSelect.is_unlocked(weapon, unlocked)
	var level: int = SaveManager.get_weapon_level(weapon)
	var cost: int = WeaponUpgrade.cost(weapon, level)
	detail.show_weapon(weapon, owned, level, cost, currency)
	upgrade_button.disabled = not owned or not WeaponUpgrade.can_upgrade(currency, weapon, level)
	var selected: bool = owned and String(weapon.id) == String(_selected_weapon().id)
	if not owned:
		var recipe: WeaponRecipe = WeaponFusion.find_for(run.weapon_recipes, weapon)
		if recipe != null:
			equip_button.text = tr(fuse_format) % NumberFormat.group(recipe.cost)
			equip_button.disabled = not WeaponFusion.can_fuse(currency, recipe, unlocked, SaveManager.get_weapon_level(recipe.a), SaveManager.get_weapon_level(recipe.b), SaveManager.unlocked_stage(String(recipe.a.id)), SaveManager.unlocked_stage(String(recipe.b.id)))
		else:
			equip_button.text = tr(buy_format) % NumberFormat.group(WeaponSelect.price(weapon, unlocked, run.weapon_unlock_costs))
			equip_button.disabled = not WeaponSelect.can_unlock(currency, weapon, unlocked, run.weapon_unlock_costs)
	else:
		equip_button.text = tr(equipped_text) if selected else tr(equip_text)
		equip_button.disabled = selected


func _selected_weapon() -> WeaponData:
	return WeaponSelect.pick(run.weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())


## 무기 카드: 3열 격자(윗줄 기본 무기, 아랫줄 합성 무기가 자기 계열 아래), 같은 폭 카드(쓰는 무기는 "(장착)", 안 산 무기는 잠김 글자). 보고 있는 카드는 금색 굵은 테두리.
func _rebuild_cards(unlocked: Array) -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	var current: WeaponData = _selected_weapon()
	# 한 열 = 한 계열(위 기본, 아래 합성)이 되도록 계열 순서를 열 단위로 채운다.
	var ordered: Array[WeaponData] = WeaponSelect.grouped(run.weapons)
	var rows: int = 2
	var cols: int = ceili(ordered.size() / float(rows))
	cards.columns = cols
	for r in rows:
		for c in cols:
			var index: int = c * rows + r
			if index < ordered.size():
				_add_card(ordered[index], unlocked, current)


func _add_card(w: WeaponData, unlocked: Array, current: WeaponData) -> void:
	var button: Button = Button.new()
	button.custom_minimum_size = card_size
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label: String = w.name_text()
	if not WeaponSelect.is_unlocked(w, unlocked):
		label = tr(locked_card) % label
		button.modulate = dim_color
		button.add_theme_font_size_override("font_size", locked_font_size)
	elif w == current:
		label = tr(equipped_card) % label
	button.text = label
	button.clip_text = true
	if w == _viewed:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color = viewed_bg
		style.border_color = name_color
		style.set_border_width_all(2)
		style.set_content_margin_all(4)
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, style)
	button.pressed.connect(_on_card_pressed.bind(w))
	cards.add_child(button)


func _on_card_pressed(w: WeaponData) -> void:
	_viewed = w
	upgrade_result.text = ""
	upgrade_result.hide()
	_refresh()


func _on_upgrade_pressed() -> void:
	_show_result(SaveManager.tx.try_upgrade_weapon(_viewed, null, run))
	_refresh()


## 안 산 무기면 사고, 산 무기면 쓸 무기로 정한다.
func _on_equip_pressed() -> void:
	if WeaponSelect.is_unlocked(_viewed, SaveManager.unlocked_weapon_ids()):
		SaveManager.set_selected_weapon(_viewed)
	elif WeaponFusion.find_for(run.weapon_recipes, _viewed) != null:
		var fused: Fusion.Result = SaveManager.tx.try_fuse_weapon(WeaponFusion.find_for(run.weapon_recipes, _viewed))
		if fused == Fusion.Result.SUCCESS:
			SaveManager.set_selected_weapon(_viewed)
		elif fused == Fusion.Result.FAIL:
			_show_result(WeaponUpgrade.Result.FAIL)
	elif SaveManager.tx.try_unlock_weapon(_viewed, run.weapon_unlock_costs):
		SaveManager.set_selected_weapon(_viewed)
	_refresh()


## 강화 결과 글자가 크게 튀어나왔다 제자리로 줄어든다.
func _show_result(result: WeaponUpgrade.Result) -> void:
	match result:
		WeaponUpgrade.Result.SUCCESS:
			upgrade_result.text = tr(success_text)
			upgrade_result.show()
			upgrade_result.modulate = success_color
		WeaponUpgrade.Result.FAIL:
			upgrade_result.text = tr(fail_text)
			upgrade_result.show()
			upgrade_result.modulate = fail_color
		WeaponUpgrade.Result.DROP:
			upgrade_result.text = tr(drop_text)
			upgrade_result.show()
			upgrade_result.modulate = drop_color
		_:
			return
	if _result_tween != null and _result_tween.is_valid():
		_result_tween.kill()
	upgrade_result.pivot_offset = Vector2(0.0, upgrade_result.size.y / 2.0)
	upgrade_result.scale = Vector2.ONE * result_pop_scale
	_result_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_result_tween.tween_property(upgrade_result, "scale", Vector2.ONE, result_pop_time)


