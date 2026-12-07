class_name SkillScreen
extends CanvasLayer
# 책임: 메인 화면의 스킬 창. 왼쪽 = 재화로 스킬 해금, 오른쪽 = 조합표(해금한 스킬 둘로 새 스킬을 영구 해금, 재료는 그대로).
# 줄은 코드로 만든다(색 네모 + 이름·태그 + 버튼). open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 스킬 목록(run.skill_pool), 스킬 조합표(run.fusions), 룬 합성표(run.rune_fusions).
@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
## 지금 쓰는 무기 이름 줄(목록은 그 무기로 쓸 수 있는 스킬만).
@export var wrong_weapon_text: String = "FUSE_WRONG_WEAPON"
## 조합 슬롯 크기와 빈 칸·결과 모름(???) 테두리 색. 조합할 수 있을 때 안내 줄(번역 키).
@export var slot_size: Vector2 = Vector2(76, 26)
@export var slot_empty_color: Color = Color(0.4, 0.4, 0.45)
@export var slot_unknown_color: Color = Color(0.85, 0.7, 0.3)
@export var fuse_hint: String = "FUSE_READY"
## 순서: 이름, 태그.
@export var skill_format: String = "%s · %s"
@export var owned_text: String = "MENU_OWNED"
## %d = 비용.
@export var unlock_format: String = "MENU_UNLOCK"
@export var fuse_format: String = "FUSE_COST"
@export var fused_text: String = "FUSE_OWNED_TAG"
## 순서: 재료 A, 재료 B, 결과(또는 ???).
@export var recipe_format: String = "FUSE_PREVIEW"
@export var pick_text: String = "FUSE_PICK"
@export var pick_hint: String = "FUSE_PICK_HINT"
@export var unknown_text: String = "FUSE_UNKNOWN"
@export var none_text: String = "FUSE_NONE"
@export var shards_format: String = "SKILL_LV_SHARDS"
@export var upgrade_format: String = "SKILL_UPGRADE_ROW"
@export var upgrade_cost_format: String = "SKILL_UPGRADE_COST"
@export var upgrade_max_text: String = "SKILL_UPGRADE_MAX"
## 스킬 줄의 조각 칸 폭(px).
@export var shards_width: float = 80.0
@export var rune_header: String = "RUNE_FUSE_HEADER"
@export var rune_stash_format: String = "RUNE_STASH"
@export var rune_stash_none: String = "RUNE_STASH_NONE"
@export var header_color: Color = Color(1, 0.86, 0.5)
@export var stash_color: Color = Color(0.7, 0.75, 0.85)
## 결과 글자(번역 키)와 색. 성공률이 100% 미만일 때 성공률(rate_format)을 줄에 붙인다.
@export var fuse_ok_text: String = "FUSE_RESULT_OK"
@export var fuse_fail_text: String = "FUSE_RESULT_FAIL"
@export var rune_fail_text: String = "RUNE_FUSE_RESULT_FAIL"
@export var upgrade_ok_text: String = "SKILL_UPGRADE_RESULT_OK"
@export var upgrade_fail_text: String = "SKILL_UPGRADE_RESULT_FAIL"
@export var rate_format: String = "FUSE_RATE"
@export var ok_color: Color = Color(1.0, 0.85, 0.3)
@export var fail_color: Color = Color(1.0, 0.45, 0.4)
@export var skill_font_size: int = 11
@export var swatch_size: Vector2 = Vector2(8, 8)
## 버튼 크기(줄 높이를 정한다).
@export var button_size: Vector2 = Vector2(64, 18)

## 조합할 스킬로 고른 것(최대 둘, 셋째를 고르면 가장 먼저 고른 것이 빠진다).
var _picked: Array[SkillData] = []
## 방금 한 조합·합성·강화의 결과 글자와 색(다시 그려도 남는다. 새로 열거나 스킬을 다시 고르면 지운다).
var _message: String = ""
var _message_color: Color = Color.WHITE
var _banner: WeaponBanner = WeaponBanner.new()

@onready var currency_label: Label = $Root/Panel/Currency
@onready var skill_list: VBoxContainer = $Root/Panel/Columns/Skills
@onready var recipe_list: VBoxContainer = $Root/Panel/Columns/Recipes
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	hide()
	close_button.pressed.connect(close)
	$Root/Panel.add_child(_banner)
	$Root/Panel.move_child(_banner, 0)
	_banner.take_label(currency_label)


func open() -> void:
	_picked.clear()
	_message = ""
	_refresh()
	show()
	close_button.grab_focus()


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
	_banner.refresh()
	var ids: Array = SaveManager.unlocked_skill_ids()
	_clear_rows(skill_list)
	for skill in LoadoutSetup.usable(run.skill_pool, RunManager.weapon_type()):
		skill_list.add_child(_make_skill_row(skill, currency, ids))
	_clear_rows(recipe_list)
	if _message != "":
		var msg: Label = _label(_message, true)
		msg.add_theme_color_override("font_color", _message_color)
		recipe_list.add_child(msg)
	recipe_list.add_child(_make_preview_row(currency, ids))
	_add_rune_section(currency)


## 헤더(첫 자식)는 두고 줄을 지운다.
func _clear_rows(list: VBoxContainer) -> void:
	for i in range(list.get_child_count() - 1, 0, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()


func _make_skill_row(skill: SkillData, currency: int, ids: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_swatch(skill.color()))
	row.add_child(_label(skill_format % [skill.title(), skill.tag_text(" ")], true))
	var shards: int = SaveManager.stash_count("shards", skill.id)
	var level: int = SaveManager.get_skill_level(skill)
	row.add_child(_fixed_label(tr(shards_format) % [level, shards] if shards > 0 or level > 0 else "", shards_width))
	if SkillUnlock.is_unlocked(skill, ids):
		row.add_child(_make_pick_button(skill))
	else:
		var button: Button = _button(tr(unlock_format) % skill.unlock_cost, not SkillUnlock.can_unlock(currency, skill, ids))
		button.pressed.connect(_on_unlock_pressed.bind(skill))
		row.add_child(button)
	return row


func _swatch(color: Color) -> ColorRect:
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = swatch_size
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = color
	return swatch


## 영어처럼 긴 언어에서도 패널을 넘지 않게 끝을 … 으로 자른다(버튼 자리를 지킨다).
func _label(text: String, expand: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", skill_font_size)
	if expand:
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _button(text: String, disabled: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", skill_font_size)
	button.disabled = disabled
	return button


func _on_unlock_pressed(skill: SkillData) -> void:
	SaveManager.try_unlock_skill(skill)
	_refresh()




## 버튼과 같은 폭의 글자(보유·조합됨 줄이 버튼 줄과 줄이 맞게).
func _fixed_label(text: String, width: float = 0.0) -> Label:
	var label: Label = _label(text, false)
	label.custom_minimum_size.x = width if width > 0.0 else button_size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## 룬 합성: 헤더, 보관한 룬 개수, 합성표 줄. 재료 룬은 합성하면 성공·실패와 상관없이 사라진다.
func _add_rune_section(currency: int) -> void:
	var stash: Dictionary = SaveManager.stash_runes()
	var header: Label = Label.new()
	header.text = tr(rune_header)
	header.add_theme_color_override("font_color", header_color)
	recipe_list.add_child(header)
	var counts: PackedStringArray = []
	for rune in _runes():
		var n: int = stash.get(String(rune.id), 0)
		if n > 0:
			counts.append("%s ×%d" % [tr(rune.display_name), n])
	var stash_label: Label = _label(tr(rune_stash_format) % (", ".join(counts) if not counts.is_empty() else tr(rune_stash_none)), true)
	stash_label.add_theme_color_override("font_color", stash_color)
	recipe_list.add_child(stash_label)
	var unlocked: Array = SaveManager.unlocked_rune_ids()
	for recipe in run.rune_fusions:
		if recipe != null and recipe.a != null and recipe.b != null and recipe.result != null:
			recipe_list.add_child(_make_rune_row(recipe, currency, stash, unlocked))


## 보관함에 나올 수 있는 룬 종류(기본 드랍 룬 + 합성표 재료·결과).
func _runes() -> Array[ElementData]:
	var out: Array[ElementData] = run.drop_runes.duplicate()
	for r in run.rune_fusions:
		if r == null:
			continue
		for e in [r.a, r.b, r.result]:
			if e != null and not out.has(e):
				out.append(e)
	return out


func _make_rune_row(recipe: RuneRecipe, currency: int, stash: Dictionary, unlocked: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_swatch(recipe.result.color))
	row.add_child(_label(tr(recipe_format) % [tr(recipe.a.display_name), tr(recipe.b.display_name), tr(recipe.result.display_name)] + _rate_text(recipe.success_rate), true))
	if unlocked.has(String(recipe.result.id)):
		row.add_child(_fixed_label(tr(fused_text)))
	else:
		var button: Button = _button(tr(fuse_format) % recipe.cost, not RuneFusion.can_fuse(currency, recipe, stash, unlocked))
		button.pressed.connect(_on_rune_fuse_pressed.bind(recipe))
		row.add_child(button)
	return row


func _on_rune_fuse_pressed(recipe: RuneRecipe) -> void:
	_report(SaveManager.try_fuse_runes(recipe), fuse_ok_text, rune_fail_text)
	_refresh()


## 조합 재료로 고르는 토글(해금한 스킬 줄). 켜면 고른 것에 들어간다.
func _make_pick_button(skill: SkillData) -> Button:
	var button: Button = _button(tr(pick_text), false)
	button.toggle_mode = true
	button.button_pressed = _picked.has(skill)
	button.toggled.connect(_on_pick_toggled.bind(skill))
	return button


func _on_pick_toggled(on: bool, skill: SkillData) -> void:
	_message = ""
	_picked.erase(skill)
	if on:
		_picked.append(skill)
		if _picked.size() > 2:
			_picked.pop_front()
	_refresh()


## 고른 스킬 둘과 결과(아직 못 만든 결과는 ???), 조합 버튼.
func _make_preview_row(currency: int, ids: Array) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	var a: SkillData = _picked[0] if _picked.size() > 0 else null
	var b: SkillData = _picked[1] if _picked.size() > 1 else null
	var recipe: FusionRecipe = Fusion.find(a, b, run.fusions)
	var made: bool = recipe != null and SkillUnlock.is_unlocked(recipe.result, ids)
	var wrong_weapon: bool = recipe != null and not recipe.result.usable_with(RunManager.weapon_type())
	var can_fuse: bool = recipe != null and not made and not wrong_weapon
	# 슬롯: [재료 A] + [재료 B] → [결과]. 결과는 조합할 수 있고 아직 못 만든 것이면 ???.
	var result_text: String = "?"
	var result_color: Color = slot_empty_color
	if recipe != null and not wrong_weapon:
		result_text = recipe.result.title() if made else "???"
		result_color = recipe.result.color() if made else slot_unknown_color
	var slots: HBoxContainer = HBoxContainer.new()
	slots.add_child(_make_slot(a.title() if a != null else "?", a.color() if a != null else slot_empty_color))
	slots.add_child(_label("+", false))
	slots.add_child(_make_slot(b.title() if b != null else "?", b.color() if b != null else slot_empty_color))
	slots.add_child(_label("→", false))
	slots.add_child(_make_slot(result_text, result_color))
	box.add_child(slots)
	# 안내 줄: 아무것도 안 골랐으면 규칙, 하나면 강화, 둘이면 조합 결과 이유.
	if _picked.size() == 1:
		box.add_child(_make_upgrade_row(a, currency))
		return box
	var status: String = tr(pick_hint)
	if _picked.size() == 2:
		if recipe == null:
			status = tr(none_text)
		elif wrong_weapon:
			status = tr(wrong_weapon_text)
		elif made:
			status = tr(fused_text)
		else:
			status = tr(fuse_hint)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_label(status.trim_prefix("→ ") + (_rate_text(recipe.success_rate) if can_fuse else ""), true))
	if can_fuse:
		var button: Button = _button(tr(fuse_format) % recipe.result.unlock_cost, not SkillUnlock.can_fuse(currency, recipe, ids))
		button.pressed.connect(_on_fuse_pressed.bind(recipe))
		row.add_child(button)
	box.add_child(row)
	return box


## 조합 슬롯 하나(테두리 색 = 스킬 색).
func _make_slot(text: String, color: Color) -> PanelContainer:
	var slot: PanelContainer = PanelContainer.new()
	slot.custom_minimum_size = slot_size
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.09)
	style.border_color = color
	style.set_border_width_all(1)
	style.set_content_margin_all(2)
	slot.add_theme_stylebox_override("panel", style)
	var label: Label = _label(text, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(label)
	return slot


func _on_fuse_pressed(recipe: FusionRecipe) -> void:
	_report(SaveManager.try_fuse(recipe), fuse_ok_text, fuse_fail_text)
	_picked.clear()
	_refresh()


## 스킬 하나만 골랐을 때: 영구 강화 줄(단계, 조각, 비용). 재화와 조각을 내고 단계를 올린다.
func _make_upgrade_row(skill: SkillData, currency: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var level: int = SaveManager.get_skill_level(skill)
	var shards: int = SaveManager.stash_count("shards", skill.id)
	row.add_child(_label(tr(upgrade_format) % [skill.title(), level, run.skill_max_level, shards, SkillUpgrade.shards_needed(level)] + _rate_text(run.skill_upgrade_success_rate), true))
	if level >= run.skill_max_level:
		row.add_child(_fixed_label(tr(upgrade_max_text)))
	else:
		var can: bool = SkillUpgrade.can_upgrade(run, currency, shards, level)
		var button: Button = _button(tr(upgrade_cost_format) % SkillUpgrade.cost(run, level), not can)
		button.pressed.connect(_on_upgrade_pressed.bind(skill))
		row.add_child(button)
	return row


func _on_upgrade_pressed(skill: SkillData) -> void:
	_report(SaveManager.try_upgrade_skill(skill, run), upgrade_ok_text, upgrade_fail_text)
	_refresh()


## 결과를 글자로 남긴다(성공·실패만. 할 수 없던 경우는 버튼이 꺼져 있어 거의 없다).
func _report(result: Fusion.Result, ok_key: String, fail_key: String) -> void:
	match result:
		Fusion.Result.SUCCESS:
			_message = tr(ok_key)
			_message_color = ok_color
		Fusion.Result.FAIL:
			_message = tr(fail_key)
			_message_color = fail_color
		_:
			_message = ""


## 성공률이 100% 미만이면 " · 성공 n%" 글자를, 아니면 빈 글자.
func _rate_text(rate: float) -> String:
	return tr(rate_format) % roundi(rate * 100.0) if rate < 1.0 else ""
