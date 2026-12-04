class_name NodePool
extends Node2D
# 책임: 풀 공통 부분. 씬(PackedScene)별로 쉬는 노드를 모아 두고, released(node) 신호를 받으면 다음 프레임에 트리에서 빼서 쉬게 한다.
# 하위 풀(EnemyPool·ProjectilePool·EffectPool)은 꺼내기(_take 뒤 붙이기·초기화)만 한다. 원점(0, 0)에 둔다.

## 씬별로 쉬고 있는 노드.
var _idle: Dictionary = {}


## 쉬는 노드를 꺼내거나 새로 만든다(새로 만들면 _created). 붙이기와 초기화는 하위 풀이 한다.
func _take(scene: PackedScene) -> Node:
	var idle: Array = _idle.get(scene, [])
	if not idle.is_empty():
		return idle.pop_back()
	var node: Node = scene.instantiate()
	node.set_meta(&"scene", scene)
	node.released.connect(_on_released)
	_created(node)
	return node


## 새로 만든 노드에 한 번만 할 일(신호 연결 등).
func _created(_node: Node) -> void:
	pass


## 쉬러 들어갈 때 할 일(초기화 등).
func _parked(_node: Node) -> void:
	pass


func _on_released(node: Node) -> void:
	# 물리·Tween·신호 콜백 도중일 수 있어 다음 프레임에 뺀다. 빼기 전에는 쉬는 목록에 넣지 않는다(꺼내기와 겹치지 않게).
	_park.call_deferred(node)


func _park(node: Node) -> void:
	if node.get_parent() != self:
		return
	remove_child(node)
	_parked(node)
	var scene: PackedScene = node.get_meta(&"scene")
	if not _idle.has(scene):
		_idle[scene] = []
	_idle[scene].append(node)


## 트리 밖에서 쉬는 노드는 자동으로 지워지지 않는다(씬 다시 시작 시 누수 방지).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for list in _idle.values():
			for node in list:
				if is_instance_valid(node):
					node.free()
