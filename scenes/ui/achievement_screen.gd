class_name AchievementScreen
extends CanvasLayer
# 책임: 메인 화면의 업적 창. 업적마다 뱃지(달성 금빛 / 미달성 회색), 이름, 설명, 진행도(지금 / 목표), 보상 외형을 카드로 보여 준다.
# 숨은 업적은 달성 전에 "???". open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

@export var run: RunData
@export var font_size: int = 10
@export var done_border: Color = Color(1.0, 0.8, 0.3)

@onready var list: VBoxContainer = $Root/Panel/Scroll/Margin/List
@onready var scroll: ScrollContainer = $Root/Panel/Scroll
@onready var close_button: Button = $Root/Panel/Close
@onready var title_label: Label = $Root/Panel/Title


func _ready() -> void:
	UiSkin.header($Root/Panel/Title)
	PadScroll.attach(scroll)
	UiSkin.frame($Root/Back)
	hide()
	close_button.pressed.connect(close)


func open() -> void:
	Achievements.check(true)
	_redraw()
	show()
	scroll.scroll_vertical = 0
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


func _redraw() -> void:
	for i in range(list.get_child_count() - 1, -1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()
	var stats: Dictionary = Achievements.stats()
	var totals: Dictionary = Achievements.totals()
	var count: int = 0
	for def in Achievements.LIST.items:
		var done: bool = Achievements.is_done(def.id)
		count += 1 if done else 0
		list.add_child(_card(def, done, stats, totals))
	title_label.text = tr("ACH_TITLE_COUNT") % [count, Achievements.LIST.items.size()]


func _card(def: AchievementData, done: bool, stats: Dictionary, totals: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.12, 0.09) if done else Color(0.11, 0.11, 0.15)
	style.border_color = done_border if done else Color(0.28, 0.28, 0.36)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 6
	style.content_margin_right = 8
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	card.add_theme_stylebox_override("panel", style)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var badge: AchievementBadge = AchievementBadge.new()
	badge.setup(def, done, 24.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var secret: bool = def.hidden and not done
	var goal: String = AchievementRules.value_text(String(def.stat), AchievementRules.target_of(def, totals))
	texts.add_child(_text(tr("ACH_HIDDEN") if secret else tr(def.display_name), font_size + 1, done_border if done else Color.WHITE))
	texts.add_child(_text(tr("ACH_HIDDEN_DESC") if secret else tr(def.description) % goal if tr(def.description).contains("%s") else tr(def.description), font_size - 1, Color(0.75, 0.75, 0.82)))
	var reward: LookData = _reward_of(def)
	if reward != null:
		texts.add_child(_text(tr("ACH_REWARD_LOOK") % tr(reward.display_name), font_size - 1, Color(0.6, 0.9, 1.0)))
	if def.reward_currency > 0 and not secret:
		texts.add_child(_text(tr("ACH_REWARD_CURRENCY") % NumberFormat.group(def.reward_currency), font_size - 1, Color(1.0, 0.85, 0.4)))
	var right: Label = _text(tr("ACH_DONE") if done else ("" if secret else AchievementRules.progress_text(def, stats, totals)), font_size, done_border if done else Color(0.7, 0.7, 0.78))
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.autowrap_mode = TextServer.AUTOWRAP_OFF
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.custom_minimum_size.x = 56.0
	row.add_child(right)
	return card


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
