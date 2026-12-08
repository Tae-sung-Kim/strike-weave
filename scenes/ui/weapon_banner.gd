class_name WeaponBanner
extends HBoxContainer
# 책임: 창 위쪽 띠. 지금 쓰는 무기의 모양과 "○○ 기준" 글자, 오른쪽 끝에 재화 글자(옮겨 받은 Label).
# 무기 모양은 WeaponData.blade_polygon을 칸에 맞춰 그린다(비어 있으면 fallback_polygon).

## 순서: 무기 이름.
@export var basis_format: String = "MENU_WEAPON_BASIS"
@export var icon_size: Vector2 = Vector2(28, 28)
@export var font_size: int = 22
## 무기에 모양 데이터가 없을 때(검) 쓰는 칼날 모양.
@export var fallback_polygon: PackedVector2Array = PackedVector2Array([Vector2(-2, -12), Vector2(2, -12), Vector2(3, 8), Vector2(6, 8), Vector2(6, 11), Vector2(-6, 11), Vector2(-6, 8), Vector2(-3, 8)])

var _icon: Control = Control.new()
var _name: Label = Label.new()
var _polygon: PackedVector2Array = PackedVector2Array()
var _color: Color = Color.WHITE


func _init() -> void:
	_icon.custom_minimum_size = icon_size
	_icon.draw.connect(_draw_icon)
	_name.add_theme_font_size_override("font_size", font_size)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_icon)
	add_child(_name)


## 재화 글자를 띠 오른쪽 끝으로 옮긴다.
func take_label(label: Label) -> void:
	label.reparent(self)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func refresh() -> void:
	var weapon: WeaponData = RunManager.weapon()
	_name.text = tr(basis_format) % tr(weapon.display_name)
	_color = weapon.blade_color
	_name.add_theme_color_override("font_color", _color)
	_polygon = weapon.blade_polygon if not weapon.blade_polygon.is_empty() else fallback_polygon
	_icon.queue_redraw()


func _draw_icon() -> void:
	if _polygon.size() < 3:
		return
	var lo: Vector2 = _polygon[0]
	var hi: Vector2 = _polygon[0]
	for p in _polygon:
		lo = lo.min(p)
		hi = hi.max(p)
	var span: Vector2 = (hi - lo).max(Vector2.ONE)
	var s: float = minf(icon_size.x / span.x, icon_size.y / span.y)
	var offset: Vector2 = (icon_size - span * s) / 2.0
	var pts: PackedVector2Array = PackedVector2Array()
	for p in _polygon:
		pts.append((p - lo) * s + offset)
	_icon.draw_colored_polygon(pts, _color)
