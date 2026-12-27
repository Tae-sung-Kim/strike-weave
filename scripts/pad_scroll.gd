class_name PadScroll
extends Node
# 포커스 받을 항목이 없는 스크롤 칸(가이드·업적·기록 글, 무기 능력치, 설명 칸)을 오른쪽 스틱(aim_up/aim_down)으로 스크롤한다.
# attach(scroll)로 스크롤 칸 아래에 붙인다. 포커스가 그 칸 안에 있으면 포커스 이동이 스크롤을 맡으므로 건드리지 않는다.

## 초당 픽셀(스틱 끝까지 밀었을 때).
const SPEED: float = 260.0
## 지난 프레임까지 남은 1픽셀 미만 몫.
var _carry: float = 0.0


static func attach(scroll: ScrollContainer) -> void:
	scroll.add_child(PadScroll.new())


## 이번 프레임만큼 스크롤한다. carry = 지난 프레임까지 남은 1픽셀 미만 몫(프레임이 빠르면 한 프레임 몫이 0으로 반올림돼 멈추지 않게). 새로 남은 몫을 돌려준다.
static func step(scroll: ScrollContainer, delta: float, carry: float = 0.0) -> float:
	var axis: float = Input.get_axis("aim_up", "aim_down")
	if axis == 0.0:
		return 0.0
	var move: float = carry + axis * SPEED * delta
	var whole: int = int(move)
	scroll.scroll_vertical += whole
	return move - whole


func _process(delta: float) -> void:
	var scroll: ScrollContainer = get_parent() as ScrollContainer
	if scroll == null or not scroll.is_visible_in_tree():
		return
	var focus: Control = scroll.get_viewport().gui_get_focus_owner()
	if focus != null and scroll.is_ancestor_of(focus):
		return
	_carry = step(scroll, delta, _carry)
