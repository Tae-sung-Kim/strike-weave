class_name AchievementToast
extends CanvasLayer
# 책임: 업적 달성·보스 전리품 획득·저장 실패 알림. 화면 위 가운데에 뱃지 + "업적 달성" + 이름을 잠깐 띄운다(전투를 멈추지 않는다). 여러 개면 차례로.

@export var show_time: float = 2.6
@export var slide: float = 14.0
## 보스 이름표(위에서 73) 바로 아래. 더 올리면 보스 체력 막대를 가린다.
@export var top_y: float = 77.0
@export var warn_color: Color = Color(1.0, 0.45, 0.4)

## [AchievementData, 윗줄 번역 키]
var _queue: Array = []
var _busy: bool = false
var _panel: PanelContainer
var _style: StyleBoxFlat
var _badge: AchievementBadge
var _title: Label
var _name: Label


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.08, 0.07, 0.1, 0.94)
	_style.border_color = AchievementBadge.GOLD
	_style.set_border_width_all(1)
	_style.set_corner_radius_all(6)
	_style.content_margin_left = 8
	_style.content_margin_right = 10
	_style.content_margin_top = 4
	_style.content_margin_bottom = 4
	_panel.add_theme_stylebox_override("panel", _style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_badge = AchievementBadge.new()
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_badge)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	_title = Label.new()
	_title.text = "ACH_UNLOCKED"
	_title.add_theme_font_size_override("font_size", 9)
	_title.add_theme_color_override("font_color", AchievementBadge.GOLD)
	texts.add_child(_title)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 12)
	texts.add_child(_name)
	row.add_child(texts)
	_panel.add_child(row)
	_panel.visible = false
	add_child(_panel)


func show_achievement(def: AchievementData) -> void:
	_queue.append([def, "ACH_UNLOCKED"])
	if not _busy:
		_next()


## 보스 전리품(장신구·스킬 조각)을 주웠을 때 같은 자리에 금빛으로 알린다. name = 번역 키.
func show_trophy(name: String) -> void:
	var def: AchievementData = AchievementData.new()
	def.category = AchievementData.Category.COLLECT
	def.display_name = name
	_queue.append([def, "TROPHY_PICKED"])
	if not _busy:
		_next()


## 옛 세이브에서 이미 달성한 업적의 재화를 한꺼번에 받았을 때 한 번 알린다.
func show_reward(amount: int) -> void:
	var def: AchievementData = AchievementData.new()
	def.display_name = "ACH_RETRO_NAME"
	def.reward_currency = amount
	_queue.append([def, "ACH_RETRO_TITLE"])
	if not _busy:
		_next()


## 저장에 실패했다. 연달아 실패해도 이미 떠 있거나 기다리는 알림이 있으면 더 쌓지 않는다.
func show_save_failed() -> void:
	if (_busy and _title.text == "SAVE_FAILED_TITLE") or _queue.any(func(e: Array) -> bool: return e[1] == "SAVE_FAILED_TITLE"):
		return
	var def: AchievementData = AchievementData.new()
	def.display_name = "SAVE_FAILED_HINT"
	_queue.append([def, "SAVE_FAILED_TITLE"])
	if not _busy:
		_next()


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		_panel.visible = false
		return
	_busy = true
	var entry: Array = _queue.pop_front()
	var def: AchievementData = entry[0]
	_title.text = entry[1]
	_badge.setup(def, true)
	var warn: bool = entry[1] == "SAVE_FAILED_TITLE"
	_badge.visible = not warn
	_style.border_color = warn_color if warn else AchievementBadge.GOLD
	_title.add_theme_color_override("font_color", _style.border_color)
	_name.text = tr(def.display_name)
	if def.reward_currency > 0:
		_name.text += "  " + tr("ACH_TOAST_CURRENCY") % NumberFormat.group(def.reward_currency)
	_panel.reset_size()
	var w: float = _panel.get_combined_minimum_size().x
	var x: float = (get_viewport().get_visible_rect().size.x - w) / 2.0
	_panel.position = Vector2(x, top_y - slide)
	_panel.modulate.a = 0.0
	_panel.visible = true
	var tween: Tween = _panel.create_tween()
	tween.tween_property(_panel, "position:y", top_y, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_panel, "modulate:a", 1.0, 0.2)
	tween.tween_interval(show_time)
	tween.tween_property(_panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(_next)
