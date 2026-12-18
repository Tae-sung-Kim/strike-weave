class_name LabelPool
extends RefCounted
# 떠오르는 글자(대미지 숫자·콤보 팝업)가 쓰는 Label 풀. 새로 만들 때 외곽선·마우스 무시를 한 번만 정한다.

var _idle: Array[Label] = []
## 지금 떠 있는 개수(한도를 넘으면 새 글자를 건너뛰는 데 쓴다).
var active: int = 0


## 쉬는 Label을 꺼내고(없으면 parent 아래에 새로 만든다) 보이게 한다.
func acquire(parent: Node, outline_size: int) -> Label:
	active += 1
	if _idle.is_empty():
		var label: Label = Label.new()
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", outline_size)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(label)
		return label
	var reused: Label = _idle.pop_back()
	reused.show()
	return reused


func release(label: Label) -> void:
	active -= 1
	label.hide()
	_idle.append(label)
