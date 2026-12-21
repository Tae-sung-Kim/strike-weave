class_name ListTabs
extends TabBar
# 책임: 목록 위의 탭 줄(예: 기본 / 조합). 탭 글자는 번역 키로 받고, 바뀌면 changed(index)를 보낸다.

signal changed(index: int)

var _keys: Array[String] = []


func setup(title_keys: Array[String], font_size: int) -> void:
	_keys = title_keys.duplicate()
	for key in title_keys:
		add_tab(tr(key))
	add_theme_font_size_override("font_size", font_size)
	add_theme_stylebox_override("tab_selected", _tab_style(Color(0.2, 0.2, 0.32), Color(0.86, 0.68, 0.32), 2))
	add_theme_stylebox_override("tab_unselected", _tab_style(Color(0.08, 0.08, 0.12), SectionBox.BOX_BORDER, 1))
	add_theme_stylebox_override("tab_hovered", _tab_style(Color(0.14, 0.14, 0.22), SectionBox.BOX_BORDER, 1))
	add_theme_color_override("font_selected_color", Color(1, 0.95, 0.8))
	add_theme_color_override("font_unselected_color", Color(0.6, 0.6, 0.68))
	tab_changed.connect(func(i: int) -> void: changed.emit(i))


## 언어가 바뀌면 탭 글자를 다시 번역한다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		for i in _keys.size():
			set_tab_title(i, tr(_keys[i]))

## 첫 탭으로 되돌린다(창을 새로 열 때). 신호는 보내지 않는다.
func reset() -> void:
	set_block_signals(true)
	current_tab = 0
	set_block_signals(false)


## 코드로 탭을 바꾼다(신호는 보내지 않는다. 호출한 쪽이 다시 그린다).
func select(index: int) -> void:
	set_block_signals(true)
	current_tab = index
	set_block_signals(false)


## 탭 하나의 모양: 칸 테두리, 위쪽 띠 두께(top)만 다르게.
func _tab_style(bg: Color, border: Color, top: int) -> StyleBoxFlat:
	return _make_style(bg, border, top)


static func _make_style(bg: Color, border: Color, top: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = bg
	style.set_border_width_all(1)
	style.border_width_top = top
	style.border_color = border
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


## 버튼으로 만든 탭(토글 + ButtonGroup)을 이 탭 줄과 같은 모양으로 꾸민다(외형·설정 창).
static func style_buttons(buttons: Array, font_size: int) -> void:
	var on: StyleBoxFlat = _make_style(Color(0.2, 0.2, 0.32), Color(0.86, 0.68, 0.32), 2)
	var off: StyleBoxFlat = _make_style(Color(0.08, 0.08, 0.12), SectionBox.BOX_BORDER, 1)
	var hover: StyleBoxFlat = _make_style(Color(0.14, 0.14, 0.22), SectionBox.BOX_BORDER, 1)
	var focus: StyleBoxFlat = _make_style(Color(0, 0, 0, 0), Color(1, 0.85, 0.45), 1)
	focus.draw_center = false
	for b: Button in buttons:
		b.add_theme_font_size_override("font_size", font_size)
		b.add_theme_stylebox_override("normal", off)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", on)
		b.add_theme_stylebox_override("hover_pressed", on)
		b.add_theme_stylebox_override("focus", focus)
		b.add_theme_color_override("font_color", Color(0.6, 0.6, 0.68))
		b.add_theme_color_override("font_hover_color", Color(0.85, 0.85, 0.92))
		b.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.8))
		b.add_theme_color_override("font_hover_pressed_color", Color(1, 0.95, 0.8))
		b.add_theme_color_override("font_focus_color", Color(1, 0.95, 0.8))
