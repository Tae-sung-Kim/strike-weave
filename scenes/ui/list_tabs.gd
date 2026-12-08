class_name ListTabs
extends TabBar
# 책임: 목록 위의 탭 줄(예: 기본 / 조합). 탭 글자는 번역 키로 받고, 바뀌면 changed(index)를 보낸다.

signal changed(index: int)


func setup(title_keys: Array[String], font_size: int) -> void:
	for key in title_keys:
		add_tab(tr(key))
	add_theme_font_size_override("font_size", font_size)
	tab_changed.connect(func(i: int) -> void: changed.emit(i))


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
