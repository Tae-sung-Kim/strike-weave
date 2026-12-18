class_name AchievementToast
extends CanvasLayer
# 책임: 업적 달성 알림. 화면 위 가운데에 뱃지 + "업적 달성" + 이름을 잠깐 띄운다(전투를 멈추지 않는다). 여러 개면 차례로.

@export var show_time: float = 2.6
@export var slide: float = 14.0
@export var top_y: float = 40.0

var _queue: Array[AchievementData] = []
var _busy: bool = false
var _panel: PanelContainer
var _badge: AchievementBadge
var _title: Label
var _name: Label


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.1, 0.94)
	style.border_color = AchievementBadge.GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 8
	style.content_margin_right = 10
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	_panel.add_theme_stylebox_override("panel", style)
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
	_queue.append(def)
	if not _busy:
		_next()


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		_panel.visible = false
		return
	_busy = true
	var def: AchievementData = _queue.pop_front()
	_badge.setup(def, true)
	_name.text = tr(def.display_name)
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
