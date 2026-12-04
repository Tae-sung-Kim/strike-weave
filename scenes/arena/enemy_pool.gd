class_name EnemyPool
extends Node2D
# 책임: 적 재사용. 꺼낸 적은 이 노드의 자식으로 붙고, 다 죽은(released) 적은 트리에서 빠져 쉬다가 다시 꺼낼 때 reset()한다.
# 원점(0, 0)에 둔다. 자식 적의 position이 곧 월드 좌표다.

## 씬(PackedScene)별로 쉬고 있는 적.
var _idle: Dictionary = {}
## 쏘는 적에게 넘겨 줄 투사체 풀. Arena가 넣어 준다.
var projectiles: ProjectilePool
## 적에게 넘겨 줄 이펙트 풀. Arena가 넣어 준다.
var effects: EffectPool

## 꺼낸 적이 소환을 요청했다(Arena가 받아서 꺼낸다).
signal summon_requested(attack: EnemyAttack, at: Vector2)


## data의 적 하나를 꺼내 at에 놓는다. 쉬는 적이 없으면 새로 만든다.
func acquire(data: EnemyData, at: Vector2, target: Node2D) -> Enemy:
	assert(data.scene != null, "EnemyData.scene이 비어 있다")
	var idle: Array = _idle.get(data.scene, [])
	var enemy: Enemy
	if idle.is_empty():
		enemy = data.scene.instantiate() as Enemy
		enemy.released.connect(_on_released)
		enemy.summon_requested.connect(summon_requested.emit)
		enemy.data = data
	else:
		enemy = idle.pop_back()
		enemy.data = data
		enemy.reset()
	enemy.target = target
	enemy.projectiles = projectiles
	enemy.effects = effects
	enemy.position = at
	add_child(enemy)
	return enemy


func _on_released(enemy: Enemy) -> void:
	# 물리 콜백·Tween 콜백 도중일 수 있어 다음 프레임에 뺀다. 빼기 전에는 쉬는 목록에 넣지 않는다(꺼내기와 겹치지 않게).
	_park.call_deferred(enemy)


func _park(enemy: Enemy) -> void:
	remove_child(enemy)
	if not _idle.has(enemy.data.scene):
		_idle[enemy.data.scene] = []
	_idle[enemy.data.scene].append(enemy)


## 트리 밖에서 쉬는 적은 자동으로 지워지지 않는다(씬 다시 시작 시 누수 방지).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for list in _idle.values():
			for enemy in list:
				if is_instance_valid(enemy):
					enemy.free()
