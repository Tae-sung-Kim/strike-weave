class_name ZoneChip
extends PanelContainer
# 책임: 지금 방의 속성 지역을 웨이브 표시 아래에 붙는 작은 이름표로 보여 준다(지역 색 테두리 + 마름모 + 이름). zone이 null이면 숨긴다.

## 이름표가 가운데 맞출 x와 위쪽 y(웨이브 표시 판 아래 가장자리에 붙인다).
@export var center_x: float = 320.0
@export var top_y: float = 31.0
@export var pop_time: float = 0.25

var _label: Label = Label.new()
var _gem: ZoneGem = ZoneGem.new()
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_gem.custom_minimum_size = Vector2(7, 7)
	_gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_gem)
	_label.theme_type_variation = &"LabelTiny"
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("outline_size", 2)
	row.add_child(_label)
	add_child(row)
	Events.zone_changed.connect(show_zone)
	show_zone(RunManager.zone())


func show_zone(zone: RoomZone) -> void:
	visible = zone != null
	if zone == null:
		return
	_label.text = tr(zone.display_name)
	_label.add_theme_color_override("font_color", zone.color.lightened(0.4))
	_gem.color = zone.color.lightened(0.2)
	_gem.queue_redraw()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(7)
	style.bg_color = Color(zone.color.darkened(0.7), 0.92)
	style.border_color = zone.color
	style.set_border_width_all(1)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 3
	style.content_margin_bottom = 4
	add_theme_stylebox_override("panel", style)
	# 크기는 다음 프레임에 정해지므로 가운데 맞춤을 미룬다. 지역이 바뀔 때 살짝 튄다.
	reset_size()
	# await 대신 한 번만 연결: 그 사이 노드가 없어지면(씬 교체) 연결도 같이 사라져 오류가 없다.
	if not get_tree().process_frame.is_connected(_pop):
		get_tree().process_frame.connect(_pop, CONNECT_ONE_SHOT)


func _pop() -> void:
	position = Vector2(center_x - size.x / 2.0, top_y)
	pivot_offset = Vector2(size.x / 2.0, 0.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	scale = Vector2(1.0, 0.2)
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, pop_time)


## 지역 색 마름모.
class ZoneGem extends Control:
	var color: Color = Color.WHITE

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -c.y), c + Vector2(c.x, 0), c + Vector2(0, c.y), c + Vector2(-c.x, 0)]), color)
