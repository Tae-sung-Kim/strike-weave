class_name MapHazards
extends Node
# 책임: 나무 그림자에 처음 들어간 플레이어를 한 번 회복시킨다(나무는 잎이 시듦). 회복량은 방이 시작된 뒤 천천히 자란다(지금 쓸지 참을지 고르게).
# Arena가 코드로 붙이고 방이 바뀔 때마다 set_trees()를 부른다.

const DATA: HazardData = preload("res://data/hazards/default.tres")

var player: Node2D
var _trees: Array[TreeObstacle] = []
var _age: float = 0.0


## 이번 방의 나무들. 자라는 시간도 처음부터.
func set_trees(trees: Array[TreeObstacle]) -> void:
	_trees = trees
	_age = 0.0


## 자란 정도(0 = 갓 시작, 1 = 다 자람).
func growth() -> float:
	return clampf(_age / maxf(0.01, DATA.tree_grow_time), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if player == null or _trees.is_empty():
		return
	_age += delta
	for tree in _trees:
		if not is_instance_valid(tree) or tree.used:
			continue
		tree.set_growth(growth())
		if tree.shade_covers(player.global_position):
			tree.mark_used()
			Events.player_heal_granted.emit(lerpf(DATA.tree_heal_min, DATA.tree_heal_max, growth()))
