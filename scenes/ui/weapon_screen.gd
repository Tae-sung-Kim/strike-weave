class_name WeaponScreen
extends CanvasLayer
# 책임: 메인 화면의 무기 창. 무기 카드를 고르고(보기), 재화로 사거나 강화하고, 쓸 무기로 정한다(SaveManager가 재화를 빼고 저장). open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 무기 목록(run.weapons). 카드로 고른다.
@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
## 실패하면 한 단계 떨어지는 단계일 때 붙는 글자.
@export var drop_warning: String = "MENU_UPGRADE_DROP"
@export var buy_format: String = "WEAPON_BUY"
@export var fuse_format: String = "WEAPON_FUSE"
@export var fuse_need: String = "WEAPON_FUSE_NEED"
@export var equip_text: String = "WEAPON_EQUIP"
@export var equipped_text: String = "WEAPON_EQUIPPED"
@export var locked_card: String = "WEAPON_CARD_LOCKED"
@export var equipped_card: String = "WEAPON_CARD_EQUIPPED"
@export var card_size: Vector2 = Vector2(0, 22)
@export var viewed_bg: Color = Color(0.25, 0.3, 0.5)
@export var name_color: Color = Color(1, 0.86, 0.5)
@export var dim_color: Color = Color(0.6, 0.62, 0.7)
@export var label_width: float = 100.0
@export var value_wrap_width: float = 150.0
@export var bonus_label_width: float = 34.0
## 단계 보너스 상자의 폭(가장 긴 보너스 글자가 들어가는 크기).
@export var bonus_box_width: float = 170.0
## 상세 칸 항목 이름(번역 키)과 안 산 무기·최대 단계 글자.
@export var stat_level: String = "WEAPON_STAT_LEVEL"
@export var stat_damage: String = "WEAPON_STAT_DAMAGE"
@export var stat_scales: String = "WEAPON_STAT_SCALES"
@export var stat_dodge: String = "WEAPON_STAT_DODGE"
@export var dodge_format: String = "DETAIL_SECONDS"
## 단계 보너스 종류 → 번역 키(% 자리에 값).
const BONUS_KEYS: Dictionary = {&"chain_time": "WEAPON_BONUS_CHAIN", &"move": "WEAPON_BONUS_MOVE", &"attack_speed": "WEAPON_BONUS_ATTACK", &"trait": "WEAPON_BONUS_TRAIT", &"focus_max": "WEAPON_BONUS_FOCUS"}
@export var trait_format: String = "WEAPON_TRAIT_DESC"
@export var stat_cost: String = "WEAPON_STAT_COST"
@export var stat_rate: String = "WEAPON_STAT_RATE"
@export var stat_max: String = "WEAPON_STAT_MAX"
@export var not_owned_text: String = "WEAPON_NOT_OWNED"
## 강화 결과 글자와 색(성공, 실패, 하락), 튀어나오는 크기·시간.
@export var success_text: String = "UPGRADE_SUCCESS"
@export var fail_text: String = "UPGRADE_FAIL"
@export var drop_text: String = "UPGRADE_DROP"
@export var success_color: Color = Color(1.0, 0.85, 0.3)
@export var fail_color: Color = Color(0.75, 0.75, 0.8)
@export var drop_color: Color = Color(1.0, 0.4, 0.4)
@export var result_pop_scale: float = 1.4
@export var result_pop_time: float = 0.2

## 강화 단계 칸(■□) 크기와 색. 칸 수는 무기의 최대 단계.
@export var pip_size: Vector2 = Vector2(14, 6)
@export var pip_on_color: Color = Color(1, 0.86, 0.5)
@export var pip_off_color: Color = Color(0.25, 0.27, 0.35)
## 단계 보너스가 있는 칸은 더 높게 그려 막대에서 위치가 보인다(받기 전 색, 받은 뒤는 pip_on_color).
@export var pip_bonus_height: float = 10.0
@export var pip_bonus_off_color: Color = Color(0.45, 0.5, 0.75)
## 비용 부족·성공률 위험 색.
@export var short_color: Color = Color(1.0, 0.45, 0.4)
@export var risky_color: Color = Color(1.0, 0.8, 0.35)
@export var safe_color: Color = Color(0.55, 0.9, 0.55)
@export var section_stats: String = "WEAPON_SECTION_STATS"
@export var section_bonus: String = "WEAPON_SECTION_BONUS"
## 상세 칸 아래 "다음 강화" 제목(번역 키).
@export var next_title: String = "WEAPON_NEXT_UPGRADE"

var _result_tween: Tween
var _name_label: Label
var _status_label: Label
var _pips: HBoxContainer
var _next_box: Control
var _bonus_grid: GridContainer
var _desc_label: Label
var _next_grid: GridContainer
## 지금 보고 있는 무기(카드로 고른 것).
var _viewed: WeaponData
var _currency: int = 0
## 상자 제목 글자들(언어가 바뀌면 다시 번역).
var _titles: Array[Label] = []

@onready var currency_label: Label = $Root/Panel/Header/Currency
@onready var upgrade_button: Button = $Root/Panel/Buttons/Upgrade
@onready var cards: GridContainer = $Root/Panel/Cards
@onready var detail_grid: GridContainer = $Root/Panel/Detail/Grid
@onready var equip_button: Button = $Root/Panel/Buttons/Equip
@onready var upgrade_result: Label = $Root/Panel/Result
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	hide()
	_build_detail()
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
		for title in _titles:
			title.text = tr(String(title.get_meta("key")))
		if visible:
			_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	var currency: int = SaveManager.get_currency()
	currency_label.text = tr(currency_format) % NumberFormat.group(currency)
	var unlocked: Array = SaveManager.unlocked_weapon_ids()
	var weapon: WeaponData = _viewed
	_rebuild_cards(unlocked)
	var owned: bool = WeaponSelect.is_unlocked(weapon, unlocked)
	var level: int = SaveManager.get_weapon_level(weapon)
	var cost: int = WeaponUpgrade.cost(weapon, level)
	_currency = currency
	_rebuild_detail(weapon, owned, level, cost)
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


## 상세 칸: 위에 무기 이름·강화 칸(■□), 가운데 능력치 줄, 아래 "다음 강화"(비용·성공률).
func _rebuild_detail(weapon: WeaponData, owned: bool, level: int, cost: int) -> void:
	_name_label.text = weapon.name_text()
	_status_label.text = tr(not_owned_text) if not owned else (tr(stat_max) % level if cost < 0 else "+%d" % level)
	_status_label.add_theme_color_override("font_color", name_color if owned else dim_color)
	while _pips.get_child_count() < weapon.max_level:
		var pip: ColorRect = ColorRect.new()
		pip.custom_minimum_size = pip_size
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.size_flags_vertical = Control.SIZE_SHRINK_END
		_pips.add_child(pip)
	while _pips.get_child_count() > weapon.max_level:
		_pips.get_child(0).free()
	for i in _pips.get_child_count():
		var pip: ColorRect = _pips.get_child(i) as ColorRect
		var bonus: bool = weapon.bonus_levels.has(i + 1)
		pip.custom_minimum_size.y = pip_bonus_height if bonus else pip_size.y
		pip.color = pip_on_color if owned and i < level else (pip_bonus_off_color if bonus else pip_off_color)
	_clear(detail_grid)
	_clear(_bonus_grid)
	_clear(_next_grid)
	if owned:
		_add_row(detail_grid, stat_damage, str(WeaponUpgrade.damage(weapon, level)) if cost < 0 else "%d → %d" % [WeaponUpgrade.damage(weapon, level), WeaponUpgrade.damage(weapon, level + 1)], Color.WHITE)
	_add_row(detail_grid, stat_scales, "×%.2f · ×%.2f · ×%.2f" % [weapon.damage_scale, weapon.attack_speed_scale, weapon.move_speed_scale], Color.WHITE)
	_add_row(detail_grid, stat_dodge, "%s · %s" % [tr(DodgeRule.name_key(weapon.dodge_kind)), tr(dodge_format) % weapon.dodge_cooldown], Color.WHITE)
	_desc_label.text = tr(weapon.description)
	var fuse_recipe: WeaponRecipe = WeaponFusion.find_for(run.weapon_recipes, weapon)
	if fuse_recipe != null and not owned:
		_add_row(detail_grid, "", tr(fuse_need) % [fuse_recipe.a.name_text(), fuse_recipe.b.name_text(), fuse_recipe.min_level, fuse_recipe.min_stage], short_color)
	_add_row(detail_grid, tr(weapon.trait_name), trait_text(weapon), name_color)
	for i in weapon.bonus_levels.size():
		var reached: bool = owned and level >= weapon.bonus_levels[i]
		_add_row(_bonus_grid, ("✓ +%d" if reached else "+%d") % weapon.bonus_levels[i], bonus_text(weapon, i), name_color if reached else dim_color)
	_next_box.visible = owned and cost >= 0
	if _next_box.visible:
		var rate: int = roundi(WeaponUpgrade.success_rate(weapon, level, SaveManager.pity_bonus("w:" + String(weapon.id), run)) * 100.0)
		_add_row(_next_grid, stat_cost, NumberFormat.group(cost), Color.WHITE if _currency >= cost else short_color)
		_add_row(_next_grid, stat_rate, "%d%%" % rate, safe_color if rate >= 100 else (risky_color if rate >= 50 else short_color))
		if level >= weapon.drop_from_level and rate < 100:
			_add_row(_next_grid, "", tr(drop_warning).trim_prefix(" · "), drop_color)


func _clear(grid: GridContainer) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()


func _add_row(grid: GridContainer, title: String, value: String, color: Color) -> void:
	var left: Label = Label.new()
	left.text = tr(title) if title != "" else ""
	left.add_theme_color_override("font_color", dim_color)
	left.custom_minimum_size.x = label_width if grid != _bonus_grid else bonus_label_width
	grid.add_child(left)
	var right: Label = Label.new()
	right.text = value
	right.add_theme_color_override("font_color", color)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 긴 설명(지팡이 집중 등)은 단어 단위로만 줄바꿈한다(Godot 자동 줄바꿈은 한글 단어를 가름).
	if grid != _bonus_grid:
		right.text = TextWrap.wrap_words(value, right.get_theme_default_font(), right.get_theme_default_font_size(), value_wrap_width)
	grid.add_child(right)


## 상세 칸 뼈대를 코드로 만든다: 이름 줄 + 강화 칸 + 구분선 + 능력치 + "다음 강화" 상자.
func _build_detail() -> void:
	var detail: PanelContainer = detail_grid.get_parent()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.16, 0.22)
	style.border_color = Color(0.32, 0.38, 0.55)
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	detail.add_theme_stylebox_override("panel", style)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	detail.add_child(body)
	var head: HBoxContainer = HBoxContainer.new()
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 22)
	_name_label.add_theme_color_override("font_color", name_color)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name_label)
	_status_label = Label.new()
	head.add_child(_status_label)
	body.add_child(head)
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 3)
	body.add_child(_pips)
	body.add_child(HSeparator.new())
	_desc_label = _small_label(Color(0.7, 0.7, 0.78))
	body.add_child(_desc_label)
	# 능력치와 단계 보너스는 상자마다 따로 스크롤한다(넘치는 상자만 스크롤바가 생김). 이름·단계 점·설명과 다음 강화는 고정.
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# 구역을 상자로 나눈다(다른 창과 같은 SectionBox 모양): 능력치 / 단계 보너스 / 다음 강화.
	detail_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 능력치(왼쪽)와 단계 보너스(오른쪽)를 나란히 두어 세로 공간을 아낀다.
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = 60.0
	body.add_child(row)
	var stats_box: PanelContainer = _section(row, section_stats, detail_grid, true)
	stats_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_grid.add_theme_constant_override("h_separation", 8)
	_bonus_grid = GridContainer.new()
	_bonus_grid.columns = 2
	_bonus_grid.add_theme_constant_override("h_separation", 16)
	_bonus_grid.add_theme_constant_override("v_separation", 1)
	_bonus_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 보너스 상자는 글자 길이만큼만 차지하고(옆으로 넘치지 않게), 남는 폭은 능력치 상자가 쓴다.
	var bonus_box: PanelContainer = _section(row, section_bonus, _bonus_grid, true)
	bonus_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	bonus_box.custom_minimum_size.x = bonus_box_width
	_next_grid = GridContainer.new()
	_next_grid.columns = 4  # 강화 비용 · 성공률을 한 줄에(세로 공간 절약)
	_next_grid.add_theme_constant_override("h_separation", 16)
	_next_grid.add_theme_constant_override("v_separation", 2)
	_next_box = _section(body, next_title, _next_grid)  # 강화 비용·성공률은 늘 보이게 스크롤 밖 고정


## 제목 줄 + 내용을 테두리 상자에 담아 parent에 붙인다(SectionBox 모양, 여백은 작게).
func _section(parent: Control, title_key: String, content: Control, scrollable: bool = false) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = SectionBox.box_style(Color(0.1, 0.11, 0.16, 0.9))
	style.set_content_margin_all(6)
	box.add_theme_stylebox_override("panel", style)
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	var title: Label = Label.new()
	title.text = tr(title_key)
	title.set_meta("key", title_key)
	_titles.append(title)
	title.add_theme_color_override("font_color", name_color)
	col.add_child(title)
	if content.get_parent() != null:
		content.get_parent().remove_child(content)
	if scrollable:
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# 스크롤바와 내용이 붙지 않게 오른쪽 여백.
		var pad: MarginContainer = MarginContainer.new()
		pad.add_theme_constant_override("margin_right", 12)
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_child(content)
		scroll.add_child(pad)
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(scroll)
	else:
		col.add_child(content)
	box.add_child(col)
	parent.add_child(box)
	return box


func _selected_weapon() -> WeaponData:
	return WeaponSelect.pick(run.weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())


## 무기 카드: 3열 격자(윗줄 기본 무기, 아랫줄 합성 무기가 자기 계열 아래), 같은 폭 카드(쓰는 무기는 ✓, 안 산 무기는 잠김 글자). 보고 있는 카드는 금색 굵은 테두리.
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
	elif w == current:
		label = tr(equipped_card) % label
	button.text = label
	button.clip_text = true
	if w == _viewed:
		var style: StyleBoxFlat = StyleBoxFlat.new()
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
	_show_result(SaveManager.try_upgrade_weapon(_viewed, null, run))
	_refresh()


## 안 산 무기면 사고, 산 무기면 쓸 무기로 정한다.
func _on_equip_pressed() -> void:
	if WeaponSelect.is_unlocked(_viewed, SaveManager.unlocked_weapon_ids()):
		SaveManager.set_selected_weapon(_viewed)
	elif WeaponFusion.find_for(run.weapon_recipes, _viewed) != null:
		var fused: Fusion.Result = SaveManager.try_fuse_weapon(WeaponFusion.find_for(run.weapon_recipes, _viewed))
		if fused == Fusion.Result.SUCCESS:
			SaveManager.set_selected_weapon(_viewed)
		elif fused == Fusion.Result.FAIL:
			_show_result(WeaponUpgrade.Result.FAIL)
	elif SaveManager.try_unlock_weapon(_viewed, run.weapon_unlock_costs):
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


func _small_label(color: Color) -> Label:
	var label: Label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label


## 고유 특성 설명: 태그 이름들과 보너스 %를 번역 문장에 채운다.
func trait_text(weapon: WeaponData) -> String:
	if weapon.focus_per_hit > 0.0:
		return tr(weapon.trait_description) % [roundi(weapon.focus_per_hit * 100.0), roundi(weapon.focus_max * 100.0)]
	var names: PackedStringArray = []
	for tag in weapon.trait_tags:
		names.append(SkillData.tag_name(tag))
	return tr(weapon.trait_description) % [" · ".join(names), roundi(weapon.trait_bonus * 100.0)]


## 단계 보너스 한 줄("콤보 제한 시간 +1초" 등). 종류별 번역 키는 BONUS_KEYS.
func bonus_text(weapon: WeaponData, index: int) -> String:
	var kind: StringName = weapon.bonus_kinds[index]
	var value: float = weapon.bonus_values[index]
	var shown: String = "%s" % snappedf(value, 0.01) if kind == WeaponBonus.CHAIN_TIME else "%d" % roundi(value * 100.0)
	return tr(BONUS_KEYS.get(kind, "")) % shown
