class_name PadScroll
extends Node
# 포커스 받을 항목이 없는 스크롤 칸(가이드·업적·기록 글, 무기 능력치, 설명 칸)을 오른쪽 스틱(aim_up/aim_down)으로 스크롤한다.
# attach(scroll)로 스크롤 칸 아래에 붙인다. 포커스가 그 칸 안에 있으면 포커스 이동이 스크롤을 맡으므로 건드리지 않는다.

## 초당 픽셀(스틱 끝까지 밀었을 때).
const SPEED: float = 260.0


static func attach(scroll: ScrollContainer) -> void:
	scroll.add_child(PadScroll.new())


static func step(scroll: ScrollContainer, delta: float) -> void:
	var axis: float = Input.get_axis("aim_up", "aim_down")
	if axis != 0.0:
		scroll.scroll_vertical += roundi(axis * SPEED * delta)


func _process(delta: float) -> void:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll == null or not scroll.is_visible_in_tree():
		return
	var focus: Control = scroll.get_viewport().gui_get_focus_owner()
	if focus != null and scroll.is_ancestor_of(focus):
		return
	step(scroll, delta)
