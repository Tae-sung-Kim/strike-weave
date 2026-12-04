class_name EnemyPool
extends NodePool
# 책임: 적 재사용. 꺼낸 적은 이 노드의 자식으로 붙고, 다 죽은(released) 적은 트리에서 빠져 쉬다가 다시 꺼낼 때 reset()한다.
# 자식 적의 position이 곧 월드 좌표다.

## 쏘는 적에게 넘겨 줄 투사체 풀. Arena가 넣어 준다.
var projectiles: ProjectilePool
## 적에게 넘겨 줄 이펙트 풀. Arena가 넣어 준다.
var effects: EffectPool

## 꺼낸 적이 소환을 요청했다(Arena가 받아서 꺼낸다).
signal summon_requested(attack: EnemyAttack, at: Vector2)


## data의 적 하나를 꺼내 at에 놓는다. 쉬는 적이 없으면 새로 만든다.
func acquire(data: EnemyData, at: Vector2, target: Node2D) -> Enemy:
	assert(data.scene != null, "EnemyData.scene이 비어 있다")
	var enemy: Enemy = _take(data.scene) as Enemy
	enemy.data = data
	# 새 적은 붙을 때 _ready에서 reset한다. 다시 쓰는 적만 여기서.
	if enemy.is_node_ready():
		enemy.reset()
	enemy.target = target
	enemy.projectiles = projectiles
	enemy.effects = effects
	enemy.position = at
	add_child(enemy)
	return enemy


func _created(node: Node) -> void:
	node.summon_requested.connect(summon_requested.emit)
