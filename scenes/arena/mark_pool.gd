class_name MarkPool
extends NodePool
# 책임: 바닥 자국(GroundMark) 재사용. 적·아이템보다 아래에 그려지게 Arena가 바닥 위에 둔다.

## 동시에 남는 자국 수. 넘으면 가장 오래된 것을 바로 거둔다.
@export var max_marks: int = 16

## 방 안인지 묻는 함수(Arena가 넣는다). 벽 위에는 자국을 남기지 않는다.
var inside: Callable = Callable()


func lay(scene: PackedScene, at: Vector2, radius: float, power: float, alpha: float = 1.0, hold_scale: float = 1.0) -> void:
	if inside.is_valid() and not inside.call(at):
		return
	if get_child_count() >= max_marks:
		_park(get_child(0))
	var mark: GroundMark = _take(scene) as GroundMark
	add_child(mark)
	mark.play(at, radius, power, alpha, hold_scale)


func _parked(node: Node) -> void:
	node.reset()
