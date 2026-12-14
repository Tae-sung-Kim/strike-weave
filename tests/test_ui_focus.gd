extends GutTest
# UiFocus: 목록을 지우고 다시 만들어도 포커스가 같은 자리 버튼으로 돌아온다(패드·키보드로 닫기·적용에 갈 수 있게).

var _root: Control
var _list: VBoxContainer
var _close: Button


func before_each() -> void:
	_root = Control.new()
	_list = VBoxContainer.new()
	_root.add_child(_list)
	_close = Button.new()
	_root.add_child(_close)
	add_child_autofree(_root)
	_fill(3)


func _fill(count: int) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for i in count:
		var b: Button = Button.new()
		b.text = str(i)
		_list.add_child(b)


func test_focus_returns_to_same_index_after_rebuild() -> void:
	(_list.get_child(1) as Button).grab_focus()
	var path: Array[int] = UiFocus.remember(_root)
	assert_eq(path, [0, 1] as Array[int])
	_fill(3)
	UiFocus.restore(_root, path, _close)
	await wait_process_frames(3)
	assert_eq(get_viewport().gui_get_focus_owner(), _list.get_child(1))


func test_falls_back_when_slot_is_gone_or_disabled() -> void:
	(_list.get_child(2) as Button).grab_focus()
	var path: Array[int] = UiFocus.remember(_root)
	_fill(1)
	UiFocus.restore(_root, path, _close)
	await wait_process_frames(3)
	assert_eq(get_viewport().gui_get_focus_owner(), _list.get_child(0), "목록이 줄면 마지막 자리")
	(_list.get_child(0) as Button).grab_focus()
	path = UiFocus.remember(_root)
	_fill(1)
	(_list.get_child(0) as Button).disabled = true
	UiFocus.restore(_root, path, _close)
	await wait_process_frames(3)
	assert_eq(get_viewport().gui_get_focus_owner(), _close, "누를 수 없으면 fallback")


func test_no_focus_inside_root_does_nothing() -> void:
	_close.release_focus()
	assert_eq(UiFocus.remember(_root), [] as Array[int])
