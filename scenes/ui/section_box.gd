class_name SectionBox
extends RefCounted
# 책임: 창 안 영역을 테두리 상자로 감싸고, 재화 뱃지·가로 구분선을 만든다(창마다 같은 모양을 쓰려고 한 곳에 둔다).

const BOX_BG: Color = Color(0.1, 0.1, 0.16, 0.9)
const BOX_BORDER: Color = Color(0.32, 0.3, 0.4)
const BADGE_BG: Color = Color(0.12, 0.1, 0.06, 1)
const BADGE_BORDER: Color = Color(0.86, 0.68, 0.32)


static func box_style(bg: Color = BOX_BG, border: Color = BOX_BORDER) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = bg
	style.set_border_width_all(1)
	style.border_color = border
	style.set_content_margin_all(12)
	return style


## content를 같은 자리에서 테두리 상자 안으로 옮긴다. 크기 설정은 상자가 이어받는다.
static func wrap(content: Control) -> PanelContainer:
	var parent: Node = content.get_parent()
	var index: int = content.get_index()
	var box: PanelContainer = PanelContainer.new()
	box.size_flags_horizontal = content.size_flags_horizontal
	box.size_flags_vertical = content.size_flags_vertical
	box.custom_minimum_size = content.custom_minimum_size
	box.add_theme_stylebox_override("panel", box_style())
	parent.remove_child(content)
	content.custom_minimum_size = Vector2.ZERO
	content.size_flags_horizontal = Control.SIZE_FILL
	content.size_flags_vertical = Control.SIZE_FILL
	parent.add_child(box)
	parent.move_child(box, index)
	box.add_child(content)
	return box


## 재화 글자를 금테 뱃지에 담는다.
static func badge(label: Label) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = box_style(BADGE_BG, BADGE_BORDER)
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	box.add_theme_stylebox_override("panel", style)
	label.reparent(box)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return box


static func divider() -> HSeparator:
	return HSeparator.new()
