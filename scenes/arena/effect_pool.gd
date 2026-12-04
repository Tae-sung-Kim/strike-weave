class_name EffectPool
extends Node2D
# 책임: 한 번 터지는 이펙트(BurstEffect) 재사용. 꺼낸 이펙트는 이 노드의 자식, 끝난 이펙트는 트리 밖에서 쉰다.
# 원점(0, 0)에 둔다. ProjectilePool과 같은 구조.

## 씬(PackedScene)별로 쉬고 있는 이펙트.
var _idle: Dictionary = {}


## scene의 이펙트를 count개 꺼내 바로 터뜨린다(겹쳐 터뜨리면 더 많아 보인다).
func play(scene: PackedScene, at: Vector2, direction: Vector2, tint: Color, size: float = 1.0, count: int = 1) -> void:
	for i in count:
		_play_one(scene, at, direction, tint, size)


func _play_one(scene: PackedScene, at: Vector2, direction: Vector2, tint: Color, size: float) -> void:
	var idle: Array = _idle.get(scene, [])
	var effect: BurstEffect
	if idle.is_empty():
		effect = scene.instantiate() as BurstEffect
		effect.set_meta(&"scene", scene)
		effect.released.connect(_on_released)
	else:
		effect = idle.pop_back()
	add_child(effect)
	effect.play(at, direction, tint, size)


func _on_released(effect: BurstEffect) -> void:
	# 신호 처리 도중일 수 있어 다음 프레임에 뺀다. 빼기 전에는 쉬는 목록에 넣지 않는다.
	_park.call_deferred(effect)


func _park(effect: BurstEffect) -> void:
	if effect.get_parent() != self:
		return
	remove_child(effect)
	effect.reset()
	var scene: PackedScene = effect.get_meta(&"scene")
	if not _idle.has(scene):
		_idle[scene] = []
	_idle[scene].append(effect)


## 트리 밖에서 쉬는 이펙트는 자동으로 지워지지 않는다(씬 다시 시작 시 누수 방지).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for list in _idle.values():
			for effect in list:
				if is_instance_valid(effect):
					effect.free()
