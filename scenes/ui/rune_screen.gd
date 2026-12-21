class_name RuneScreen
extends CanvasLayer
# 책임: 메인 화면의 룬 합성 창. 보관한 룬 개수와 합성표(룬 + 룬 → 새 룬)를 보인다.
# 합성하면 재료 룬과 재화가 사라지고(실패해도), 성공하면 결과 룬이 보관함에 1개 들어간다. 재료만 있으면 몇 번이든 한다.
# 줄은 코드로 만든다. open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 룬 합성표(run.rune_fusions)와 기본 드랍 룬(run.drop_runes).
@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
## 순서: 재료 A 이름·보유·필요, 재료 B 이름·보유·필요, 결과. 재료가 모자라면 빨강.
@export var recipe_format: String = "RUNE_RECIPE"
@export var cost_format: String = "RUNE_FUSE_COST"
@export var rate_format: String = "FUSE_RATE"
## 합성 결과 글자가 그 줄에 머무는 시간(초). 지나면 원래 글자로 돌아온다.
@export var message_time: float = 2.0
@export var ok_text: String = "RUNE_FUSE_RESULT_OK"
@export var fail_text: String = "RUNE_FUSE_RESULT_FAIL"
## 보관함 영역 배경과 테두리 색.
@export var ok_color: Color = Color(1.0, 0.85, 0.3)
@export var fail_color: Color = Color(1.0, 0.45, 0.4)
@export var font_size: int = 11
@export var swatch_size: Vector2 = Vector2(8, 8)
@export var button_size: Vector2 = Vector2(64, 20)
@export var scrollbar_gap: float = 10.0
## 합성표 칩: 재료 칩과 결과 칩 크기, 결과 칩 테두리 굵기.
@export var material_chip_size: Vector2 = Vector2(104, 22)
@export var result_chip_size: Vector2 = Vector2(184, 24)
@export var result_border: int = 1
## 합성표 카드(줄)와 합성 버튼 색.
@export var card_color: Color = Color(0.13, 0.14, 0.19)
@export var card_border: Color = Color(0.25, 0.27, 0.35)
@export var ready_color: Color = Color(0.45, 0.62, 0.55)
@export var button_color: Color = Color(0.2, 0.34, 0.3)

## 방금 한 합성의 결과 글자와 색(다시 그려도 남고, 새로 열면 지운다).
var _message: String = ""
var _message_recipe: RuneRecipe
var _message_color: Color = Color.WHITE

@onready var currency_label: Label = $Root/Panel/Currency
@onready var recipe_list: VBoxContainer = $Root/Panel/Scroll/Margin/Recipes
@onready var scroll: ScrollContainer = $Root/Panel/Scroll
@onready var close_button: Button = $Root/Panel/Close


## 합성 전 확인 창.
var _confirm: ConfirmDialog = ConfirmDialog.new()


func _ready() -> void:
	UiSkin.frame($Root/Back)
	hide()
	close_button.pressed.connect(close)
	_build_frame()
	add_child(_confirm)


func open() -> void:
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
	if _confirm.visible:
		return
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## 목록을 다시 그린다. 포커스가 다시 만든 버튼에 있었으면 같은 자리 버튼으로 돌려준다(UiFocus).
func _refresh() -> void:
	UiFocus.redraw($Root, _redraw, close_button)


func _redraw() -> void:
	var currency: int = SaveManager.get_currency()
	var stash: Dictionary = SaveManager.stash_runes()
	currency_label.text = tr(currency_format) % NumberFormat.group(currency)
	for i in range(recipe_list.get_child_count() - 1, -1, -1):
		var old: Node = recipe_list.get_child(i)
		recipe_list.remove_child(old)
		old.queue_free()
	for recipe in run.rune_fusions:
		if recipe != null and recipe.a != null and recipe.b != null and recipe.result != null:
			recipe_list.add_child(_make_row(recipe, currency, stash))


## 합성표 한 줄: [재료 A n/필요] + [재료 B n/필요] → [결과(크게, 성공률 포함)] [합성 버튼].
## 재료 칩은 모자라면 빨강 글자, 결과 칩은 룬 색 테두리를 굵게 해서 눈에 띄게 한다.
func _make_row(recipe: RuneRecipe, currency: int, stash: Dictionary) -> PanelContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER  # 칩 폭이 고정이라 가운데 모아 끝까지 늘어지지 않게
	var need_a: int = RuneFusion.need_a(recipe)
	var need_b: int = RuneFusion.need_b(recipe)
	var have_a: int = stash.get(String(recipe.a.id), 0)
	var have_b: int = stash.get(String(recipe.b.id), 0)
	row.add_child(_make_material(recipe.a, have_a, need_a))
	if need_b > 0:
		row.add_child(_label("+", false))
		row.add_child(_make_material(recipe.b, have_b, need_b))
	row.add_child(_label("→", false))
	var result_text: String = recipe.result.name_text() + " (%d)" % stash.get(String(recipe.result.id), 0)
	if recipe.success_rate < 1.0:
		result_text += tr(rate_format) % roundi(recipe.success_rate * 100.0)  # 한 줄로(줄 높이를 줄여 더 많이 보이게)
	var result_chip: PanelContainer = _make_box(result_text, recipe.result.color, result_chip_size, result_border, true)
	if _message != "" and recipe == _message_recipe:
		# 방금 합성한 줄: 결과 칸에 성공·실패 글자를 그 색으로 보인다.
		(result_chip.get_child(0) as Label).text = _message
		(result_chip.get_child(0) as Label).add_theme_color_override("font_color", _message_color)
	row.add_child(result_chip)
	var button: Button = Button.new()
	button.text = tr(cost_format) % NumberFormat.group(recipe.cost)
	button.custom_minimum_size = button_size
	button.add_theme_font_size_override("font_size", font_size)
	button.disabled = not RuneFusion.can_fuse(currency, recipe, stash)
	_style_fuse_button(button)
	button.pressed.connect(_on_fuse_pressed.bind(recipe))
	row.add_child(button)
	# 스크롤바가 버튼을 덮지 않게 오른쪽을 비워 둔다.
	var gap: Control = Control.new()
	gap.custom_minimum_size.x = scrollbar_gap
	row.add_child(gap)
	return _wrap_card(row, RuneFusion.can_fuse(currency, recipe, stash))


## 재료 칩: "이름 가진 개수/필요". 모자라면 글자가 빨강.
func _make_material(rune: ElementData, have: int, need: int) -> PanelContainer:
	var chip: PanelContainer = _make_box("%s %d/%d" % [rune.name_text(), have, need], rune.color, material_chip_size, 1)
	if have < need:
		(chip.get_child(0) as Label).add_theme_color_override("font_color", fail_color)
	return chip


## 색 테두리 칸 하나(글자는 가운데, 줄바꿈 가능). border = 테두리 굵기.
func _make_box(text: String, color: Color, min_size: Vector2, border: int, strong: bool = false) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.custom_minimum_size = min_size
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = Color(color, 0.18 if strong else 0.07)
	style.border_color = color if strong else Color(color, 0.4)
	style.set_border_width_all(border)
	style.set_content_margin_all(2)
	box.add_theme_stylebox_override("panel", style)
	var label: Label = _label(text, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


## 합성 전에 확인: 재료 룬(사라진다)과 값, 성공률이 100% 미만이면 실패하면 룬·재화를 잃는다는 경고.
func _on_fuse_pressed(recipe: RuneRecipe) -> void:
	var items: PackedStringArray = ["%s ×%d + %s ×%d → %s" % [recipe.a.name_text(), recipe.count_a, recipe.b.name_text(), recipe.count_b, recipe.result.name_text()], tr("CONFIRM_COST") % NumberFormat.group(recipe.cost)]
	var warnings: PackedStringArray = [tr("RUNE_FUSE_WARN_LOST")]
	if recipe.success_rate < 1.0:
		warnings.append(tr("CONFIRM_FAIL_RUNES") % roundi(recipe.success_rate * 100.0))
	_confirm.open("RUNE_FUSE_ASK", items, warnings, tr(cost_format) % NumberFormat.group(recipe.cost), _do_fuse.bind(recipe))


func _do_fuse(recipe: RuneRecipe) -> void:
	_message_recipe = recipe
	match SaveManager.tx.try_fuse_runes(recipe):
		Fusion.Result.SUCCESS:
			_message = tr(ok_text) % recipe.result.name_text()
			_message_color = ok_color
		Fusion.Result.FAIL:
			_message = tr(fail_text)
			_message_color = fail_color
		_:
			_message = ""
	_refresh()
	if _message != "":
		_clear_message_later(recipe)


## 영어처럼 긴 언어에서도 패널을 넘지 않게 끝을 … 으로 자른다.
func _label(text: String, expand: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	if expand:
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## 합성표 한 줄을 카드로 묶는다. 합성할 수 없는 줄은 흐리게 해서 할 수 있는 줄이 차분하게 눈에 띄게 한다.
func _wrap_card(row: Control, ready: bool) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = card_color
	style.border_color = card_border
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", style)
	card.modulate = Color.WHITE if ready else Color(1, 1, 1, 0.55)
	card.add_child(row)
	return card


## 합성 버튼: 은은한 청록(누를 수 있음) / 어두운 회색(재료·재화 부족). 칩과 다른 색이라 버튼으로 읽힌다.
func _style_fuse_button(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color = button_color.lightened(0.15) if state == "hover" else button_color
		style.border_color = ready_color.darkened(0.2)
		style.set_border_width_all(1)
		style.set_content_margin_all(4)
		button.add_theme_stylebox_override(state, style)
	var off: StyleBoxFlat = StyleBoxFlat.new()
	off.set_corner_radius_all(4)
	off.bg_color = Color(0.12, 0.12, 0.15)
	off.border_color = Color(0.25, 0.25, 0.3)
	off.set_border_width_all(1)
	off.set_content_margin_all(4)
	button.add_theme_stylebox_override("disabled", off)
	button.add_theme_color_override("font_color", Color.WHITE)


## 다른 창과 같은 틀: 제목 띠(재화 뱃지) + 구분선 + 탭과 내용을 감싼 테두리 상자.
func _build_frame() -> void:
	var panel: VBoxContainer = $Root/Panel
	panel.add_theme_constant_override("separation", 12)
	$Root/Panel/Header.queue_free()
	var banner: WeaponBanner = WeaponBanner.new()
	banner.title_key = "MENU_RUNES"
	banner.show_basis = false
	panel.add_child(banner)
	panel.move_child(banner, 0)
	banner.take_label(currency_label)
	banner.refresh()
	var rule: HSeparator = SectionBox.divider()
	panel.add_child(rule)
	panel.move_child(rule, 1)
	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	panel.add_child(body)
	panel.move_child(body, 2)
	for node in [scroll]:
		node.reparent(body)
	SectionBox.wrap(body)


## message_time 뒤에 아직 같은 줄의 같은 글자면 지우고 다시 그린다(그 사이 다른 합성을 했으면 건드리지 않는다).
func _clear_message_later(recipe: RuneRecipe) -> void:
	var shown: String = _message
	await get_tree().create_timer(message_time).timeout
	if _message_recipe == recipe and _message == shown and is_inside_tree():
		_message = ""
		_refresh()
