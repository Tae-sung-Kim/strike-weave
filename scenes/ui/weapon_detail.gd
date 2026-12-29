class_name WeaponDetail
extends PanelContainer
# 책임: 무기 창의 상세 칸. 위에 무기 이름·강화 칸(■□), 가운데 능력치와 단계 보너스, 아래 "다음 강화"(비용·성공률).
# 무기 창이 show_weapon()을 부른다. 글자는 번역 키(translations/strings.csv), 색·크기는 에디터에서 고친다.

@export var run: RunData
## 실패하면 한 단계 떨어지는 단계일 때 붙는 글자와 색.
@export var drop_warning: String = "MENU_UPGRADE_DROP"
@export var drop_warn_color: Color = Color(1.0, 0.4, 0.4)
@export var fuse_need: String = "WEAPON_FUSE_NEED"
@export var name_color: Color = Color(1, 0.86, 0.5)
@export var dim_color: Color = Color(0.6, 0.62, 0.7)
@export var label_width: float = 90.0
@export var value_wrap_width: float = 128.0
@export var bonus_label_width: float = 34.0
## 단계 보너스 글자 크기와 줄 간격(8줄이 스크롤 없이 한눈에 보이게).
@export var bonus_font_size: int = 9
@export var bonus_line_gap: int = 0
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
@export var stat_cost: String = "WEAPON_STAT_COST"
@export var stat_rate: String = "WEAPON_STAT_RATE"
@export var stat_max: String = "WEAPON_STAT_MAX"
@export var not_owned_text: String = "WEAPON_NOT_OWNED"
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

var _name_label: Label
var _status_label: Label
var _pips: HBoxContainer
var _pip_numbers: HBoxContainer
var _warn_label: Label
var _next_box: Control
var _bonus_grid: GridContainer
var _desc_label: Label
var _next_grid: GridContainer
var _currency: int = 0
## 상자 제목 글자들(언어가 바뀌면 다시 번역).
var _titles: Array[Label] = []

@onready var detail_grid: GridContainer = $Grid


func _ready() -> void:
	_build()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		for title in _titles:
			title.text = tr(String(title.get_meta("key")))


## 보는 무기의 이름·강화 칸·능력치·단계 보너스·다음 강화를 새로 채운다(currency = 지금 재화, 비용 부족 색용).
func show_weapon(weapon: WeaponData, owned: bool, level: int, cost: int, currency: int) -> void:
	_currency = currency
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
	_update_pip_numbers(weapon, owned, level)
	_clear(detail_grid)
	_clear(_bonus_grid)
	_clear(_next_grid)
	if owned:
		_add_row(detail_grid, stat_damage, str(WeaponUpgrade.damage(weapon, level)) if cost < 0 else "%d → %d" % [WeaponUpgrade.damage(weapon, level), WeaponUpgrade.damage(weapon, level + 1)], Color.WHITE)
	_add_row(detail_grid, stat_scales, "%.2f · %.2f · %.2f · %.2f" % [weapon.damage_scale, weapon.attack_speed_scale, weapon.move_speed_scale, weapon.max_hp_scale], Color.WHITE)
	_add_row(detail_grid, stat_dodge, "%s · %s" % [tr(DodgeRule.name_key(weapon.dodge_kind)), tr(dodge_format) % weapon.dodge_cooldown], Color.WHITE)
	_desc_label.text = tr(weapon.description)
	var fuse_recipe: WeaponRecipe = WeaponFusion.find_for(run.weapon_recipes, weapon)
	if fuse_recipe != null and not owned:
		_add_row(detail_grid, "", tr(fuse_need) % [fuse_recipe.a.name_text(), fuse_recipe.b.name_text(), fuse_recipe.min_level, fuse_recipe.min_stage], short_color)
	_add_row(detail_grid, tr(weapon.trait_name), trait_text(weapon), name_color)
	for i in weapon.bonus_levels.size():
		var reached: bool = owned and level >= weapon.bonus_levels[i]
		_add_row(_bonus_grid, ("● +%d" if reached else "+%d") % weapon.bonus_levels[i], bonus_text(weapon, i), name_color if reached else dim_color)
	_warn_label.text = ""
	_warn_label.add_theme_color_override("font_color", drop_warn_color)
	if not owned:
		_warn_label.text = "-"
		_warn_label.add_theme_color_override("font_color", dim_color)
	elif cost < 0:
		_warn_label.text = tr(stat_max) % level
		_warn_label.add_theme_color_override("font_color", dim_color)
	else:
		var rate: int = roundi(WeaponUpgrade.success_rate(weapon, level, SaveManager.tx.pity_bonus("w:" + String(weapon.id), run)) * 100.0)
		_add_row(_next_grid, stat_cost, NumberFormat.group(cost), Color.WHITE if _currency >= cost else short_color)
		_add_row(_next_grid, stat_rate, "%d%%" % rate, safe_color if rate >= 100 else (risky_color if rate >= 50 else short_color))
		if WeaponUpgrade.drops_on_fail(weapon, level) and rate < 100:
			_warn_label.text = tr(drop_warning).trim_prefix(" · ")


## 칸 아래 숫자 줄을 최대 단계만큼 맞추고 색을 칠한다(지금 단계 = 금색, 보너스 단계 = 밝게, 나머지 흐리게).
func _update_pip_numbers(weapon: WeaponData, owned: bool, level: int) -> void:
	while _pip_numbers.get_child_count() < weapon.max_level:
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 8)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_pip_numbers.add_child(label)
	while _pip_numbers.get_child_count() > weapon.max_level:
		_pip_numbers.get_child(0).free()
	for i in _pip_numbers.get_child_count():
		var label: Label = _pip_numbers.get_child(i) as Label
		label.text = str(i + 1)
		var color: Color = dim_color
		if owned and i + 1 == level:
			color = pip_on_color
		elif weapon.bonus_levels.has(i + 1):
			color = pip_bonus_off_color.lightened(0.4)
		label.add_theme_color_override("font_color", color)


func _clear(grid: GridContainer) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()


func _add_row(grid: GridContainer, title: String, value: String, color: Color) -> void:
	var left: Label = Label.new()
	left.text = tr(title) if title != "" else ""
	left.add_theme_color_override("font_color", dim_color)
	left.custom_minimum_size.x = 0.0 if grid == _next_grid else (label_width if grid != _bonus_grid else bonus_label_width)
	grid.add_child(left)
	var right: Label = Label.new()
	right.text = value
	right.add_theme_color_override("font_color", color)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 긴 설명(지팡이 집중 등)은 단어 단위로만 줄바꿈한다(Godot 자동 줄바꿈은 한글 단어를 가름).
	if grid == _bonus_grid:
		left.add_theme_font_size_override("font_size", bonus_font_size)
		right.add_theme_font_size_override("font_size", bonus_font_size)
	else:
		right.text = TextWrap.wrap_words(value, right.get_theme_default_font(), right.get_theme_default_font_size(), value_wrap_width)
	grid.add_child(right)
## 상세 칸 뼈대를 코드로 만든다: 이름 줄 + 강화 칸 + 구분선 + 능력치 + "다음 강화" 상자.
func _build() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = Color(0.14, 0.16, 0.22)
	style.border_color = Color(0.32, 0.38, 0.55)
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var body: VBoxContainer = VBoxContainer.new()
	body.add_theme_constant_override("separation", 2)
	add_child(body)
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
	# 칸 아래 단계 숫자(1~최대). 지금 단계는 금색으로 눈에 띄게 한다.
	_pip_numbers = HBoxContainer.new()
	_pip_numbers.add_theme_constant_override("separation", 3)
	body.add_child(_pip_numbers)
	body.add_child(HSeparator.new())
	_desc_label = _small_label(Color(0.7, 0.7, 0.78))
	body.add_child(_desc_label)
	# 능력치와 단계 보너스는 상자마다 따로 스크롤한다(넘치는 상자만 스크롤바가 생김). 이름·단계 점·설명과 다음 강화는 고정.
	size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	_bonus_grid.add_theme_constant_override("v_separation", bonus_line_gap)
	_bonus_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 보너스 상자는 글자 길이만큼만 차지하고(옆으로 넘치지 않게), 남는 폭은 능력치 상자가 쓴다.
	var bonus_box: PanelContainer = _section(row, section_bonus, _bonus_grid, true)
	bonus_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	bonus_box.custom_minimum_size.x = bonus_box_width
	_next_grid = GridContainer.new()
	_next_grid.columns = 4  # 강화 비용 · 성공률을 한 줄에(세로 공간 절약)
	_next_grid.add_theme_constant_override("h_separation", 6)
	_next_grid.add_theme_constant_override("v_separation", 2)
	# "다음 강화" 한 줄 상자: 제목 + 강화 비용·성공률 + (7강 이상) 하락 경고. 늘 보여서 위치가 바뀌지 않는다.
	var next_row: HBoxContainer = HBoxContainer.new()
	next_row.add_theme_constant_override("separation", 12)
	_next_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_warn_label = Label.new()
	_warn_label.add_theme_font_size_override("font_size", 9)
	_warn_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_row.add_child(_next_grid)
	next_row.add_child(_warn_label)
	_next_box = _section(body, next_title, next_row, false, true)


## 제목 줄 + 내용을 테두리 상자에 담아 parent에 붙인다(SectionBox 모양, 여백은 작게). inline_title이면 제목 옆에 내용을 놓는다.
func _section(parent: Control, title_key: String, content: Control, scrollable: bool = false, inline_title: bool = false) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = SectionBox.box_style(Color(0.1, 0.11, 0.16, 0.9))
	style.set_content_margin_all(6)
	box.add_theme_stylebox_override("panel", style)
	# inline_title = 제목과 내용을 한 줄에 놓는다("다음 강화" 상자).
	var col: BoxContainer = HBoxContainer.new() if inline_title else VBoxContainer.new()
	col.add_theme_constant_override("separation", 14 if inline_title else 2)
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
		PadScroll.attach(scroll)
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
