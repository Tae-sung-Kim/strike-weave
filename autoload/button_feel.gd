extends Node
# 책임: 모든 버튼의 눌림 손맛. 씬에 들어오는 버튼에 자동으로 붙인다(Sfx의 버튼 소리와 같은 방식).
# 누르면 쏙 들어가고 떼면 튕기며 돌아온다. 레벨업 카드의 hover 확대와 같은 Tween 칸(meta "hover_tween")을 써서 겹치지 않는다.

## 눌렀을 때 크기, 들어가는 시간, 튕겨 돌아오는 시간(초).
@export var press_scale: float = 0.92
@export var press_time: float = 0.05
@export var release_time: float = 0.18

const TWEEN_META: StringName = &"hover_tween"
const CONNECTED_META: StringName = &"button_feel"
## 떼었을 때 돌아갈 크기(레벨업 카드는 hover 중이면 그 크기를 여기에 적는다). 없으면 1.
const REST_META: StringName = &"rest_scale"


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button == null:
		return
	# 다시 붙을 때(remove_child 후 add_child)도 불리므로 한 번만 연결한다.
	if button.has_meta(CONNECTED_META):
		return
	button.set_meta(CONNECTED_META, true)
	button.button_down.connect(_press.bind(button))
	button.button_up.connect(_release.bind(button))


func _press(button: BaseButton) -> void:
	if button.disabled:
		return
	button.pivot_offset = button.size / 2.0
	_tween(button, Vector2.ONE * press_scale, press_time, Tween.TRANS_QUAD)


## 쉬는 크기(rest_scale, 기본 1)로 튕겨 돌아온다.
func _release(button: BaseButton) -> void:
	if not button.is_inside_tree():
		return
	_tween(button, Vector2.ONE * float(button.get_meta(REST_META, 1.0)), release_time, Tween.TRANS_BACK)


func _tween(button: BaseButton, to: Vector2, time: float, trans: Tween.TransitionType) -> void:
	# get_meta(키, null)은 4.7에서 키가 없을 때 오류를 내므로 has_meta로 먼저 확인한다.
	if button.has_meta(TWEEN_META):
		var old: Tween = button.get_meta(TWEEN_META)
		if old != null and old.is_valid():
			old.kill()
	var tween: Tween = button.create_tween().set_trans(trans).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", to, time)
	button.set_meta(TWEEN_META, tween)
