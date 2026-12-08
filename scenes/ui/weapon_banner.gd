class_name WeaponBanner
extends HBoxContainer
# 책임: 창 위쪽 제목 띠. 왼쪽 창 제목, 가운데 지금 쓰는 무기 모양과 "○○ 기준", 오른쪽 끝 재화 뱃지(옮겨 받은 Label).
# 무기 모양은 WeaponData.blade_polygon을 칸에 맞춰 그린다(비어 있으면 fallback_polygon).

## 창 제목 번역 키(창이 정한다).
@export var title_key: String = ""
## false면 "○○ 기준"(무기 모양·이름)을 숨긴다(무기와 상관없는 창).
@export var show_basis: bool = true
## 순서: 무기 이름.
@export var basis_format: String = "MENU_WEAPON_BASIS"
@export var icon_size: Vector2 = Vector2(18, 18)
@export var title_font_size: int = 22
@export var title_color: Color = Color(1, 0.86, 0.5)
## 무기에 모양 데이터가 없을 때(검) 쓰는 칼날 모양.
@export var fallback_polygon: PackedVector2Array = PackedVector2Array([Vector2(-2, -12), Vector2(2, -12), Vector2(3, 8), Vector2(6, 8), Vector2(6, 11), Vector2(-6, 11), Vector2(-6, 8), Vector2(-3, 8)])

var _title: Label = Label.new()
var _icon: Control = Control.new()
var _name: Label = Label.new()
var _polygon: PackedVector2Array = PackedVector2Array()
var _color: Color = Color.WHITE


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_title.add_theme_font_size_override("font_size", title_font_size)
	_title.add_theme_color_override("font_color", title_color)
	_icon.custom_minimum_size = icon_size
	_icon.size_flags_vertical = Control.SIZE_SHRINK_END
	_icon.draw.connect(_draw_icon)
	_name.theme_type_variation = &"LabelSmall"
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.size_flags_vertical = Control.SIZE_SHRINK_END
	add_child(_title)
	add_child(_icon)
	add_child(_name)


## 재화 글자를 금테 뱃지에 담아 띠 오른쪽 끝에 둔다.
func take_label(label: Label) -> void:
	var badge: PanelContainer = SectionBox.badge(label)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(badge)


func refresh() -> void:
	var weapon: WeaponData = RunManager.weapon()
	_title.text = tr(title_key)
	_name.text = tr(basis_format) % tr(weapon.display_name)
	_color = weapon.blade_color
	_name.add_theme_color_override("font_color", _color)
	_polygon = weapon.blade_polygon if not weapon.blade_polygon.is_empty() else fallback_polygon
	_icon.queue_redraw()
	_icon.visible = show_basis
	_name.visible = show_basis
	_title.size_flags_horizontal = Control.SIZE_FILL if show_basis else Control.SIZE_EXPAND_FILL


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
