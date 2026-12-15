class_name EnemyPool
extends NodePool
# 책임: 적 재사용. 꺼낸 적은 이 노드의 자식으로 붙고, 다 죽은(released) 적은 트리에서 빠져 쉬다가 다시 꺼낼 때 reset()한다.
# 자식 적의 position이 곧 월드 좌표다.

## 쏘는 적에게 넘겨 줄 투사체 풀. Arena가 넣어 준다.
var projectiles: ProjectilePool
## 적에게 넘겨 줄 이펙트 풀. Arena가 넣어 준다.
var effects: EffectPool
## 꺼내는 적의 강함 배율(체력). Arena가 판 시작 때 넣는다.
var power: float = 1.0
## 꺼내는 적에게 넘길 나무 그림자. Arena가 넣는다.
var shadows: ShadowField
## 꺼내는 적에게 넘길 물웅덩이(느려짐). Arena가 넣는다.
var hazards: HazardField
## 꺼내는 적에게 넘길 속성 지형(불 화상). Arena가 넣는다.
var terrain: TerrainField
## 지금 방의 속성 지역. 같은 속성 적은 더 강하고 크게 꺼낸다. Arena가 넣는다.
var zone: RoomZone

## 꺼낸 적이 소환을 요청했다(Arena가 받아서 꺼낸다).
signal summon_requested(attack: EnemyAttack, at: Vector2)
## 꺼낸 보스가 속성 지형 깔기를 요청했다(Arena가 받는다).
signal patch_requested(attack: EnemyAttack, at: Vector2)


## data의 적 하나를 꺼내 at에 놓는다. 쉬는 적이 없으면 새로 만든다.
func acquire(data: EnemyData, at: Vector2, target: Node2D) -> Enemy:
	assert(data.scene != null, "EnemyData.scene이 비어 있다")
	var enemy: Enemy = _take(data.scene) as Enemy
	enemy.data = data
	var native: bool = ZoneBias.is_native(data, zone)
	enemy.power = power * (zone.native_hp_scale if native else 1.0)
	enemy.size_mult = zone.native_size_scale if native else 1.0
	enemy.shadows = shadows
	enemy.hazards = hazards
	enemy.terrain = terrain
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
	node.patch_requested.connect(patch_requested.emit)
