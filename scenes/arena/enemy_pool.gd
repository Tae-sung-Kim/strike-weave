class_name EnemyPool
extends NodePool
# 책임: 적 재사용. 꺼낸 적은 이 노드의 자식으로 붙고, 다 죽은(released) 적은 트리에서 빠져 쉬다가 다시 꺼낼 때 reset()한다.
# 자식 적의 position이 곧 월드 좌표다. 공격 순서도 정한다: 한꺼번에 공격하는 수와 시작 간격을 RunData 값으로 막는다.

## 쏘는 적에게 넘겨 줄 투사체 풀. Arena가 넣어 준다.
var projectiles: ProjectilePool
## 적에게 넘겨 줄 이펙트 풀. Arena가 넣어 준다.
var effects: EffectPool
## 꺼내는 적의 강함 배율(체력). Arena가 판 시작 때 넣는다.
var power: float = 1.0
## 꺼내는 적에게 넘길 속성 지형(불 화상). Arena가 넣는다.
var terrain: TerrainField
## 지금 방의 속성 지역. 같은 속성 적은 더 강하고 크게 꺼낸다. Arena가 넣는다.
var zone: RoomZone

## 꺼낸 적이 소환을 요청했다(Arena가 받아서 꺼낸다).
signal summon_requested(attack: EnemyAttack, at: Vector2)
## 꺼낸 보스가 속성 지형 깔기를 요청했다(Arena가 받는다).
signal patch_requested(attack: EnemyAttack, at: Vector2)


## 지금 공격 중인 몫의 합(물리 프레임마다 다시 센다)과 새 공격이 시작되지 않는 남은 시간(초).
var _turns_used: int = 0
var _turn_wait: float = 0.0
## 공격하려고 기다리는 적(먼저 온 순서)과 이번 프레임에 차례를 물어본 적. 안 물어본 적(죽음·기절·멀어짐)은 줄에서 빠진다.
var _queue: Array[Enemy] = []
var _asked: Dictionary = {}


func _ready() -> void:
	Events.dodge_used.connect(func(_cooldown: float) -> void: _turn_wait = maxf(_turn_wait, RunManager.run_data().enemy_attack_dodge_pause))


## 자식 적들보다 먼저 돈다. 죽거나 끊긴 공격을 따로 돌려받지 않아도 되게 매번 새로 센다.
func _physics_process(delta: float) -> void:
	_turn_wait -= delta
	_turns_used = 0
	_queue = _queue.filter(func(enemy: Enemy) -> bool: return _asked.has(enemy))
	_asked.clear()
	for child in get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and not enemy.data.is_boss:
			_turns_used += enemy.attacker.turn_in_use()


## 적이 공격을 시작하려고 한다. 줄 맨 앞이고 자리가 있으면 차지하고 true.
func _take_turn(cost: int, enemy: Enemy) -> bool:
	var run: RunData = RunManager.run_data()
	_asked[enemy] = true
	if not _queue.has(enemy):
		_queue.append(enemy)
	if _queue[0] != enemy or _turn_wait > 0.0 or _turns_used + cost > run.enemy_attack_limit:
		return false
	_turns_used += cost
	_turn_wait = run.enemy_attack_gap
	_queue.pop_front()
	return true


## data의 적 하나를 꺼내 at에 놓는다. 쉬는 적이 없으면 새로 만든다.
func acquire(data: EnemyData, at: Vector2, target: Node2D) -> Enemy:
	assert(data.scene != null, "EnemyData.scene이 비어 있다")
	var enemy: Enemy = _take(data.scene) as Enemy
	enemy.data = data
	var native: bool = ZoneBias.is_native(data, zone)
	enemy.power = power * (zone.native_hp_scale if native else 1.0)
	enemy.size_mult = zone.native_size_scale if native else 1.0
	enemy.terrain = terrain
	# 새 적은 붙을 때 _ready에서 reset한다. 다시 쓰는 적만 여기서.
	if enemy.is_node_ready():
		enemy.reset()
	enemy.target = target
	enemy.projectiles = projectiles
	enemy.effects = effects
	enemy.position = at
	add_child(enemy)
	enemy.attacker.take_turn = Callable() if data.is_boss else _take_turn.bind(enemy)
	return enemy


func _created(node: Node) -> void:
	(node.get_node("Visual/Shadow") as CanvasItem).z_index = ArenaDepth.GROUND_Z
	node.summon_requested.connect(summon_requested.emit)
	node.patch_requested.connect(patch_requested.emit)
