class_name UiFocus
extends RefCounted
# 화면 목록을 지우고 다시 만들면 포커스를 가진 버튼도 같이 사라져서, 패드·키보드로는 닫기·적용 버튼에 갈 수 없게 된다.
# 다시 만들기 전에 포커스 위치(root부터 자식 번호 길)를 기억하고, 다시 만든 뒤 같은 자리의 버튼에 포커스를 돌려준다.


## 포커스가 root 안에 있으면 root부터 그 컨트롤까지의 자식 번호 길. 없으면 빈 배열.
static func remember(root: Control) -> Array[int]:
	var path: Array[int] = []
	var focus: Control = root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
	if focus == null or not root.is_ancestor_of(focus):
		return path
	var node: Node = focus
	while node != root:
		path.push_front(node.get_index())
		node = node.get_parent()
	return path


## 다시 만든 뒤(옛 노드가 치워진 다음 프레임) 같은 자리 컨트롤에 포커스를 준다. 그 자리가 없거나 누를 수 없으면 가까운 자리, 그래도 없으면 fallback.
static func restore(root: Control, path: Array[int], fallback: Control) -> void:
	if path.is_empty() or not root.is_inside_tree():
		return
	await root.get_tree().process_frame
	if not is_instance_valid(root) or not root.is_visible_in_tree():
		return
	var target: Control = _walk(root, path)
	if target == null:
		target = fallback
	if target != null and is_instance_valid(target) and target.is_inside_tree():
		target.grab_focus()


static func _walk(root: Control, path: Array[int]) -> Control:
	var node: Node = root
	for index in path:
		if node.get_child_count() == 0:
			break
		node = node.get_child(mini(index, node.get_child_count() - 1))
	var control: Control = node as Control
	if control == null or control.focus_mode == Control.FOCUS_NONE or not control.is_visible_in_tree():
		return null
	var button: BaseButton = control as BaseButton
	if button != null and button.disabled:
		return null
	return control


## 목록을 다시 그리고(redraw) 포커스를 같은 자리로 돌려준다. 화면의 _refresh가 이것 하나만 부르면 된다.
static func redraw(root: Control, redraw_fn: Callable, fallback: Control) -> void:
	var path: Array[int] = remember(root)
	redraw_fn.call()
	restore(root, path, fallback)
