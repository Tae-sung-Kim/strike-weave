extends Node2D
# 책임: 적 생성, 전투, 클리어 판정. 다음에 무엇을 할지는 RunManager가 정하므로 시그널로만 알린다.
# RunManager의 wave_started를 받아 스폰하고, 그 웨이브의 적을 모두 잡으면 wave_cleared를 보낸다.

## 적이 나오는 사각형(벽 안쪽). 이 사각형의 테두리 위 랜덤 지점에서 나온다.
@export var spawn_area: Rect2 = Rect2(24, 24, 592, 312)
## 플레이어와 이만큼(px) 이상 떨어진 곳에서만 나온다.
@export var spawn_min_distance: float = 140.0
## 거리 조건을 맞는 지점을 찾는 시도 횟수. 다 실패하면 시도한 지점 중 가장 먼 곳.
@export var spawn_tries: int = 8
## 마지막 적이 죽은 뒤 클리어를 알리기까지 기다리는 시간(초). 사망 연출이 끝나고 선택 창이 뜨게 Enemy.death_time보다 길게.
@export var clear_delay: float = 0.5

var _wave_index: int = -1
var _queue: Array[EnemyData] = []
var _next: int = 0
var _alive: int = 0
var _max_alive: int = 0
var _interval: float = 0.0
var _spawn_timer: float = 0.0
var _wave_active: bool = false
var _has_time_limit: bool = false
var _time_left: float = 0.0

@onready var player: Player = $Player
@onready var pool: EnemyPool = $EnemyPool
@onready var projectile_pool: ProjectilePool = $ProjectilePool
@onready var effect_pool: EffectPool = $EffectPool


func _ready() -> void:
	pool.projectiles = projectile_pool
	pool.effects = effect_pool
	player.caster.projectiles = projectile_pool
	player.caster.effect_pool = effect_pool
	pool.summon_requested.connect(_on_summon_requested)
	Events.wave_started.connect(_on_wave_started)
	Events.enemy_died.connect(_on_enemy_died)
	# 다음 프레임에 알린다: HUD 등 다른 노드가 연결을 마친 뒤 첫 웨이브가 시작되게.
	Events.arena_ready.emit.call_deferred()


func _physics_process(delta: float) -> void:
	if _wave_active and _has_time_limit:
		_time_left -= delta
		if _time_left <= 0.0:
			_has_time_limit = false
			# 지역 변수로 넘긴다: 받는 쪽(RunManager)이 그 자리에서 다음 웨이브를 시작해 _wave_index가 바뀌면
			# 뒤에 받는 쪽은 바뀐 값을 본다(GDScript가 멤버 변수를 인자로 직접 넘김).
			var index: int = _wave_index
			Events.wave_timed_out.emit(index)
	if _next >= _queue.size():
		return
	_spawn_timer -= delta
	if _spawn_timer > 0.0 or _alive >= _max_alive:
		return
	_spawn_timer = _interval
	pool.acquire(_queue[_next], _pick_spawn_point(), player)
	_next += 1
	_alive += 1


func _on_wave_started(wave_index: int, _total: int, wave: WaveData) -> void:
	_wave_index = wave_index
	# 앞 웨이브가 시간 초과로 넘어왔으면 살아 있는 적(_alive)과 아직 안 나온 적은 이어진다.
	var queue: Array[EnemyData] = []
	for i in range(_next, _queue.size()):
		queue.append(_queue[i])
	queue.append_array(WaveSchedule.build(wave))
	_queue = queue
	_next = 0
	_max_alive = maxi(1, wave.max_alive)
	_interval = wave.spawn_interval
	_spawn_timer = 0.0
	_wave_active = true
	_has_time_limit = wave.time_limit > 0.0
	_time_left = wave.time_limit
	_check_cleared()


## 소환된 부하도 이 웨이브의 적이다(다 잡아야 클리어).
func _on_summon_requested(attack: EnemyAttack, at: Vector2) -> void:
	if attack.summon_enemy == null:
		return
	for i in attack.summon_count:
		var offset: Vector2 = Vector2.from_angle(TAU * i / attack.summon_count) * attack.summon_radius
		var p: Vector2 = (at + offset).clamp(spawn_area.position, spawn_area.end)
		pool.acquire(attack.summon_enemy, p, player)
		_alive += 1


func _on_enemy_died(_enemy_id: StringName, _xp: int) -> void:
	_alive -= 1
	_check_cleared()


func _check_cleared() -> void:
	if not _wave_active or _alive > 0 or _next < _queue.size():
		return
	_wave_active = false
	_queue.clear()
	_next = 0
	var index: int = _wave_index
	# Arena가 먼저 사라지면(씬 전환) 연결도 끊겨 알리지 않는다(Arena 메서드라서). 지난 웨이브 알림은 RunManager가 무시한다.
	get_tree().create_timer(clear_delay).timeout.connect(_emit_cleared.bind(index))


func _emit_cleared(index: int) -> void:
	Events.wave_cleared.emit(index)


func _pick_spawn_point() -> Vector2:
	var best: Vector2 = spawn_area.position
	var best_dist: float = -1.0
	for i in spawn_tries:
		var p: Vector2 = _random_edge_point()
		var d: float = p.distance_to(player.global_position)
		if d >= spawn_min_distance:
			return p
		if d > best_dist:
			best = p
			best_dist = d
	return best


func _random_edge_point() -> Vector2:
	var r: Rect2 = spawn_area
	match randi() % 4:
		0:
			return Vector2(randf_range(r.position.x, r.end.x), r.position.y)
		1:
			return Vector2(randf_range(r.position.x, r.end.x), r.end.y)
		2:
			return Vector2(r.position.x, randf_range(r.position.y, r.end.y))
		_:
			return Vector2(r.end.x, randf_range(r.position.y, r.end.y))
