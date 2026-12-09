class_name TerrainPatch
extends Node2D
# 책임: 속성 지형 하나를 바닥에 칠한다(반투명 원 + 테두리 + 강해짐/약해짐 속성 표시). 외부 그림 없음. 효과 판정은 TerrainField가 한다.

const BOOST_COLOR: Color = Color(0.5, 1.0, 0.55)
const PENALTY_COLOR: Color = Color(1.0, 0.45, 0.35)

var color: Color = Color.WHITE
var radius: float = 40.0


func setup(terrain: TerrainData, zone_radius: float) -> void:
	color = terrain.color
	radius = zone_radius
	for child in get_children():
		child.queue_free()
	# 위 줄: ▲ 같은 속성(강해짐), 아래 줄: ▼ 반대 속성(약해짐).
	_add_row(-7.0, terrain.tag, true)
	if terrain.opposite != &"":
		_add_row(7.0, terrain.opposite, false)
	queue_redraw()


func _add_row(y: float, tag: StringName, boost: bool) -> void:
	var label: Label = Label.new()
	label.text = tr("ELEMENT_" + String(tag).to_upper())
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", BOOST_COLOR if boost else PENALTY_COLOR)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(-6.0, y - 7.0)
	add_child(label)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(color, minf(1.0, color.a * 2.5)), 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -4), Vector2(-8, -4), Vector2(-11, -10)]), BOOST_COLOR)
	if get_child_count() > 1:
		draw_colored_polygon(PackedVector2Array([Vector2(-14, 4), Vector2(-8, 4), Vector2(-11, 10)]), PENALTY_COLOR)
