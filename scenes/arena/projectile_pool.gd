class_name ProjectilePool
extends Node2D
# 책임: 투사체 재사용(적·플레이어 공용). 꺼낸 투사체는 이 노드의 자식, 다 쓴(released) 투사체는 트리 밖에서 쉰다.
# 원점(0, 0)에 둔다.

## 씬(PackedScene)별로 쉬고 있는 투사체.
var _idle: Dictionary = {}


## scene의 투사체 하나를 꺼낸다. 쉬는 것이 없으면 새로 만든다. 쏘는 쪽이 launch()를 부른다.
func acquire(scene: PackedScene) -> Projectile:
	var idle: Array = _idle.get(scene, [])
	var projectile: Projectile
	if idle.is_empty():
		projectile = scene.instantiate() as Projectile
		projectile.set_meta(&"scene", scene)
		projectile.released.connect(_on_released)
	else:
		projectile = idle.pop_back()
	add_child(projectile)
	projectile.reset()
	return projectile


func _on_released(projectile: Projectile) -> void:
	# 물리 콜백 도중일 수 있어 다음 프레임에 뺀다. 빼기 전에는 쉬는 목록에 넣지 않는다.
	_park.call_deferred(projectile)


func _park(projectile: Projectile) -> void:
	remove_child(projectile)
	projectile.reset()
	var scene: PackedScene = projectile.get_meta(&"scene")
	if not _idle.has(scene):
		_idle[scene] = []
	_idle[scene].append(projectile)


## 트리 밖에서 쉬는 투사체는 자동으로 지워지지 않는다(씬 다시 시작 시 누수 방지).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for list in _idle.values():
			for projectile in list:
				if is_instance_valid(projectile):
					projectile.free()
