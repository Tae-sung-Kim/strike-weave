class_name UiPop
extends RefCounted
# 패널이 작고 흐리게 시작해 커지며 나타나는 연출(일시정지 창·결과 창). 공용.


## root를 from_scale·투명에서 시작해 time초 동안 키운다. previous(이전 Tween)는 끄고, 새 Tween을 돌려준다(owner가 들고 있다가 다음에 넘긴다).
static func play(owner: Node, root: Control, previous: Tween, from_scale: float, time: float) -> Tween:
	if previous != null and previous.is_valid():
		previous.kill()
	root.pivot_offset = root.size / 2.0
	root.scale = Vector2.ONE * from_scale
	root.modulate.a = 0.0
	var tween: Tween = owner.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "scale", Vector2.ONE, time)
	tween.tween_property(root, "modulate:a", 1.0, time * 0.6)
	return tween
