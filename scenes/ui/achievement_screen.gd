class_name AchievementScreen
extends CanvasLayer
# 책임: 메인 화면의 업적 창. 한 줄에 4칸 격자(뱃지, 이름, 진행 막대)로 보여 주고, 고른 칸의 설명·보상·진행도는 아래 상자에 보인다.
# 탭으로 전체 / 달성 / 미달성만 볼 수 있다. 숨은 업적은 달성 전에 "???". open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

@export var run: RunData
@export var font_size: int = 10
@export var done_border: Color = Color(1.0, 0.8, 0.3)

## 격자 한 칸의 높이(px).
@export var cell_height: float = 46.0
## 아래 설명 상자의 높이(px). 줄 수가 달라도 창이 흔들리지 않게 고정한다.
@export var detail_height: float = 52.0

enum Tab { ALL, DONE, LEFT }

@onready var list: GridContainer = $Root/Panel/Scroll/Margin/List
@onready var scroll: ScrollContainer = $Root/Panel/Scroll
@onready var close_button: Button = $Root/Panel/Close
@onready var title_label: Label = $Root/Panel/Title

var _tabs: ListTabs = ListTabs.new()
var _detail: PanelContainer = PanelContainer.new()


func _ready() -> void:
	UiSkin.header($Root/Panel/Title)
	PadScroll.attach(scroll)
	UiSkin.frame($Root/Back)
	_tabs.setup(["ACH_TAB_ALL", "ACH_TAB_DONE", "ACH_TAB_LEFT"], font_size)
	_tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
	_tabs.changed.connect(func(_i: int) -> void: _redraw())
	$Root/Panel.add_child(_tabs)
	$Root/Panel.move_child(_tabs, scroll.get_index())
	_detail.custom_minimum_size.y = detail_height
	_detail.add_theme_stylebox_override("panel", _style(Color(0.09, 0.09, 0.13), Color(0.4, 0.36, 0.28)))
	$Root/Panel.add_child(_detail)
	$Root/Panel.move_child(_detail, close_button.get_index())
	hide()
	close_button.pressed.connect(close)


func open() -> void:
	Achievements.check(true)
	_tabs.reset()
	_redraw()
	show()
	(list.get_child(0) as Button).grab_focus()
	# 자리 배치 전에 포커스를 따라가며 첫 줄이 잘린 채로 밀리는 것을 되돌린다.
	await get_tree().process_frame
	scroll.scroll_vertical = 0


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _redraw() -> void:
	for i in range(list.get_child_count() - 1, -1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()
	scroll.scroll_vertical = 0
	var stats: Dictionary = Achievements.stats()
	var totals: Dictionary = Achievements.totals()
	var group: ButtonGroup = ButtonGroup.new()
	var count: int = 0
	for def in Achievements.LIST.items:
		var done: bool = Achievements.is_done(def.id)
		count += 1 if done else 0
		if _tabs.current_tab == Tab.ALL or done == (_tabs.current_tab == Tab.DONE):
			var cell: Button = _cell(def, done, AchievementRules.progress(def, stats, totals))
			cell.button_group = group
			cell.toggled.connect(func(on: bool) -> void:
				if on:
					_show_detail(def, done, stats, totals))
			list.add_child(cell)
	title_label.text = tr("ACH_TITLE_COUNT") % [count, Achievements.LIST.items.size()]
	if list.get_child_count() > 0:
		(list.get_child(0) as Button).button_pressed = true
	else:
		_clear_detail()
		_detail.add_child(_text(tr("ACH_EMPTY"), font_size, Color(0.75, 0.75, 0.82)))


## 격자 한 칸. 키보드·패드는 옮겨 가기만 해도 고른 것이 된다.
func _cell(def: AchievementData, done: bool, progress: float) -> Button:
	var cell: Button = Button.new()
	cell.toggle_mode = true
	cell.custom_minimum_size.y = cell_height
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.focus_entered.connect(cell.set_pressed.bind(true))
	var fill: Color = Color(0.14, 0.12, 0.09) if done else Color(0.11, 0.11, 0.15)
	var normal: StyleBoxFlat = _style(fill, done_border.darkened(0.35) if done else Color(0.28, 0.28, 0.36))
	var picked: StyleBoxFlat = _style(fill.lightened(0.1), Color(1.0, 0.95, 0.8))
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		cell.add_theme_stylebox_override(state, normal if state in ["normal", "hover"] else picked)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(box)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var badge: AchievementBadge = AchievementBadge.new()
	badge.setup(def, done, 20.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var secret: bool = def.hidden and not done
	var title: Label = _text(tr("ACH_HIDDEN") if secret else tr(def.display_name), font_size, done_border if done else Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.max_lines_visible = 2
	title.add_theme_constant_override("line_spacing", -2)
	row.add_child(title)
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 4.0
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = 1.0 if done else (0.0 if secret else progress)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _bar_style(Color(0.05, 0.05, 0.08)))
	bar.add_theme_stylebox_override("fill", _bar_style(done_border if done else Color(0.45, 0.65, 0.95)))
	box.add_child(bar)
	return cell


func _show_detail(def: AchievementData, done: bool, stats: Dictionary, totals: Dictionary) -> void:
	_clear_detail()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_detail.add_child(row)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var secret: bool = def.hidden and not done
	var goal: String = AchievementRules.value_text(String(def.stat), AchievementRules.target_of(def, totals))
	texts.add_child(_text(tr("ACH_HIDDEN") if secret else tr(def.display_name), font_size + 1, done_border if done else Color.WHITE))
	texts.add_child(_text(tr("ACH_HIDDEN_DESC") if secret else tr(def.description) % goal if tr(def.description).contains("%s") else tr(def.description), font_size, Color(0.75, 0.75, 0.82)))
	var rewards: PackedStringArray = []
	var reward: LookData = _reward_of(def)
	if reward != null:
		rewards.append(tr("ACH_REWARD_LOOK") % tr(reward.display_name))
	if def.reward_currency > 0 and not secret:
		rewards.append(tr("ACH_REWARD_CURRENCY") % NumberFormat.group(def.reward_currency))
	if not rewards.is_empty():
		texts.add_child(_text(" · ".join(rewards), font_size, Color(1.0, 0.85, 0.4)))
	var right: Label = _text(tr("ACH_DONE") if done else ("" if secret else AchievementRules.progress_text(def, stats, totals)), font_size + 1, done_border if done else Color(0.8, 0.8, 0.88))
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(right)


func _clear_detail() -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func _bar_style(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	return style


func _reward_of(def: AchievementData) -> LookData:
	if run == null:
		return null
	for look in run.looks:
		if look.achievement == def.id:
			return look
	return null


func _text(value: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
