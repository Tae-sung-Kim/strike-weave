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
## 클리어 때 남은 바닥 아이템이 하나씩 빨려 오는 시차(초)와, 다 들어온 뒤 창을 열기까지 쉬는 시간(초).
@export var pickup_fly_stagger: float = 0.08
@export var pickup_settle_time: float = 0.3
## 바닥 아이템 씬(Pickup). RunManager가 정한 드랍을 놓는다.
@export var pickup_scene: PackedScene
## 맵 장애물: 배치(ObstacleLayout)와 기둥 씬. 판이 시작될 때 한 번 놓는다(움직이지 않아 풀링 없음).
@export var obstacles: ObstacleLayout
@export var pillar_scene: PackedScene
@export var tree_scene: PackedScene
## 속성 지형: 종류(불·물·번개 …), 개수(판마다 min~max 중 무작위), 반지름(px), 서로 간격(px). 판마다 무작위로 놓는다(영역은 obstacles.area).
@export var terrains: Array[TerrainData] = []
@export var terrain_count_min: int = 1
@export var terrain_count_max: int = 1
@export var terrain_radius: float = 38.0
@export var terrain_min_gap: float = 100.0

## 보스 후보를 고르는 난수(판마다 새로 섞인다).
var _boss_rng: RandomNumberGenerator = RandomNumberGenerator.new()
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
## 이번 웨이브에 놓인 장애물·나무·지형 노드(다음 웨이브 시작 때 지운다)와, 계속 쓰는 그림자·지형 판정.
var _map_nodes: Array[Node] = []
var _shadows: ShadowField = ShadowField.new()
var _terrain: TerrainField = TerrainField.new()
var _hazards: MapHazards
## 지금 방의 속성 지역(null = 기본 맵). RunManager가 zone_changed로 알린다.
var _zone: RoomZone

## 이번 방의 모양(3점 미만 = 기본 직사각형)과 전체 크기.
var _shape: PackedVector2Array = PackedVector2Array()
var room_walls: RoomWalls
const ROOM_BOUNDS: Rect2 = Rect2(0, 0, 640, 360)
## 장애물·지형·스폰이 벽에서 떨어져야 하는 거리(px).
const SHAPE_MARGIN: float = 22.0
## 벽에 입히는 지역 색의 세기(0 = 안 입힘, 1 = 바닥과 같음).
@export var wall_tint_mix: float = 0.45

@onready var player: Player = $Player
@onready var pool: EnemyPool = $EnemyPool
@onready var projectile_pool: ProjectilePool = $ProjectilePool
@onready var effect_pool: EffectPool = $EffectPool
@onready var pickups: Node2D = $Pickups


func _ready() -> void:
	# 방 모양 벽: 바닥 바로 위(지형·장애물·캐릭터 아래)에 둔다. 씬 파일은 건드리지 않고 코드로 붙인다.
	room_walls = RoomWalls.new()
	add_child(room_walls)
	move_child(room_walls, $Floor.get_index() + 1)
	_boss_rng.randomize()
	var kill_bursts: KillBursts = KillBursts.new()
	add_child(kill_bursts)
	pool.shadows = _shadows
	_hazards = MapHazards.new()
	_hazards.player = player
	add_child(_hazards)
	move_child(_hazards, $Floor.get_index() + 1)
	pool.hazards = _hazards.field
	pool.terrain = _terrain
	player.hazards = _hazards.field
	player.caster.rain.bounds = spawn_area
	player.caster.rain.inside = _inside
	player.health.shadows = _shadows
	player.caster.terrain = _terrain
	player.health.terrain = _terrain
	pool.projectiles = projectile_pool
	pool.effects = effect_pool
	pool.power = player.enemy_power
	player.caster.projectiles = projectile_pool
	player.caster.effect_pool = effect_pool
	pool.summon_requested.connect(_on_summon_requested)
	Events.zone_changed.connect(_on_zone_changed)
	Events.wave_started.connect(_on_wave_started)
	Events.enemy_died.connect(_on_enemy_died)
	Events.loot_dropped.connect(_on_loot_dropped)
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
	_rebuild_map(wave)
	# 무한 모드는 깊어질수록 적이 강해진다(체력은 풀, 받는 대미지는 플레이어 쪽).
	var depth: float = RunManager.depth_power(wave_index)
	pool.power = player.enemy_power * depth
	player.health.enemy_power = player.enemy_power * depth
	# 앞 웨이브가 시간 초과로 넘어왔으면 살아 있는 적(_alive)과 아직 안 나온 적은 이어진다.
	var queue: Array[EnemyData] = []
	for i in range(_next, _queue.size()):
		queue.append(_queue[i])
	var built: Array[EnemyData] = WaveSchedule.build(wave, RunManager.tier().extra_enemy_ratio)
	if wave.is_boss_wave:
		var boss: EnemyData = BossPick.pick(built[0], wave.boss_alternatives, RunManager.tier().alt_boss_chance, _boss_rng) if not built.is_empty() else null
		if boss != null:
			built[0] = boss
	var zone: RoomZone = RunManager.zone()
	if zone != null:
		built = ZoneBias.bias_queue(built, wave, zone.element, zone.enemy_swap_chance, _boss_rng)
	queue.append_array(built)
	_queue = queue
	_next = 0
	_max_alive = maxi(1, wave.max_alive)
	_interval = wave.spawn_interval
	_spawn_timer = 0.0
	_wave_active = true
	_has_time_limit = RunManager.wave_time_limit(wave) > 0.0
	_time_left = RunManager.wave_time_limit(wave)
	_check_cleared()


## 소환된 부하·분열한 새끼도 이 웨이브의 적이다(다 잡아야 클리어).
func _on_summon_requested(attack: EnemyAttack, at: Vector2) -> void:
	if attack.summon_enemy == null:
		return
	for i in attack.summon_count:
		var offset: Vector2 = Vector2.from_angle(TAU * i / attack.summon_count) * attack.summon_radius
		var p: Vector2 = (at + offset).clamp(spawn_area.position, spawn_area.end)
		# 죽는 순간(물리 콜백 안)에도 불릴 수 있어 붙이기는 미룬다. 수는 바로 세서 웨이브가 먼저 끝나지 않게.
		pool.acquire.call_deferred(attack.summon_enemy, p, player)
		_alive += 1


func _on_enemy_died(_data: EnemyData, _at: Vector2) -> void:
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
	get_tree().create_timer(clear_delay, false).timeout.connect(_gather_pickups.bind(index))


## 남은 바닥 아이템을 플레이어에게 빨아들이고, 다 들어온 뒤 클리어를 알린다(선택 창 전에 이번 판 드랍에 들어가게). 없으면 바로.
func _gather_pickups(index: int) -> void:
	var flying: int = 0
	var fly_time: float = 0.0
	for p in pickups.get_children():
		var pickup: Pickup = p as Pickup
		if pickup.fly_to(player, flying * pickup_fly_stagger):
			flying += 1
			fly_time = pickup.fly_time
	if flying == 0:
		_emit_cleared(index)
		return
	var wait: float = (flying - 1) * pickup_fly_stagger + fly_time + pickup_settle_time
	get_tree().create_timer(wait, false).timeout.connect(_emit_cleared.bind(index))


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
	if RoomShape.has_shape(_shape):
		return RoomShape.edge_point(_shape, SHAPE_MARGIN, _boss_rng)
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


## 적이 죽은 자리에 바닥 아이템을 놓는다. 적이 죽는 물리 콜백 중이라 다음 프레임에 붙인다.
func _on_loot_dropped(item: Resource, at: Vector2) -> void:
	var p: Pickup = pickup_scene.instantiate()
	pickups.add_child.call_deferred(p)
	p.setup.call_deferred(item, at)


## 웨이브가 시작될 때 장애물·나무·지형을 지우고 새로 뽑는다(웨이브 사이 쉬는 시간에 바뀐다). 판정 객체는 하나를 계속 써서(남은 적이 쥐고 있어도) 내용만 갈아 끼운다.
func _rebuild_map(wave: WaveData) -> void:
	for n in _map_nodes:
		n.queue_free()
	_map_nodes.clear()
	# 방 모양: 지역에 모양이 있고 보스 방이 아니면 모양 밖을 벽으로 막는다.
	_shape = _zone.shape_points if _zone != null and not wave.is_boss_wave else PackedVector2Array()
	room_walls.set_shape(ROOM_BOUNDS, _shape)
	_place_obstacles()
	_place_terrain()
	player.caster.rain.clear()
	var taken: Array[Vector2] = [player.global_position]
	for n in _map_nodes:
		taken.append((n as Node2D).position)
	_hazards.rebuild(obstacles.area, obstacles.center, taken, _inside)


## 기둥과 나무를 놓는다(무작위 또는 고정 위치). 가운데와 플레이어가 서 있는 자리는 비우고, 나무 그림자는 ShadowField에 넣는다.
func _place_obstacles() -> void:
	if obstacles == null:
		return
	var pillar_positions: Array[Vector2] = obstacles.positions
	var tree_positions: Array[Vector2] = obstacles.tree_positions
	if obstacles.randomize_positions:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		var taken: Array[Vector2] = [player.global_position]
		pillar_positions = ObstaclePlacer.place(rng.randi_range(obstacles.pillar_count, maxi(obstacles.pillar_count, obstacles.pillar_count_max)), obstacles.area, obstacles.center, obstacles.center_clear, obstacles.min_gap, taken, rng, 30, _inside)
		taken.append_array(pillar_positions)
		tree_positions = ObstaclePlacer.place(rng.randi_range(obstacles.tree_count, maxi(obstacles.tree_count, obstacles.tree_count_max)), obstacles.area, obstacles.center, obstacles.center_clear, obstacles.min_gap, taken, rng, 30, _inside)
	if pillar_scene != null:
		for pos in pillar_positions:
			var pillar: Pillar = pillar_scene.instantiate() as Pillar
			add_child(pillar)
			_map_nodes.append(pillar)
			pillar.position = pos
			pillar.setup(obstacles.radius)
	var centers: Array[Vector2] = []
	var trees: Array[TreeObstacle] = []
	if tree_scene != null:
		for pos in tree_positions:
			var tree: TreeObstacle = tree_scene.instantiate() as TreeObstacle
			add_child(tree)
			_map_nodes.append(tree)
			tree.position = pos
			tree.setup(obstacles.tree_radius, obstacles.shadow_offset, obstacles.shadow_radius)
			trees.append(tree)
			centers.append(pos + obstacles.shadow_offset)
	_shadows.set_zones(centers, obstacles.shadow_radius, obstacles.shadow_miss_chance)
	_hazards.set_trees(trees)


## 속성 지형을 무작위로 놓고(바닥에 칠함) TerrainField를 갈아 끼운다. 종류는 돌아가며 쓴다.
func _place_terrain() -> void:
	if terrains.is_empty() or obstacles == null:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	# 지형은 장애물·나무 뒤에 놓아 겹치지 않게 한다(지형 위 글자가 가려지지 않게).
	var taken: Array[Vector2] = [player.global_position]
	for n in _map_nodes:
		taken.append((n as Node2D).position)
	var count: int = rng.randi_range(terrain_count_min, maxi(terrain_count_min, terrain_count_max))
	var centers: Array[Vector2] = ObstaclePlacer.place(count, obstacles.area.grow_individual(-(terrain_radius - 24.0), 0.0, -(terrain_radius - 24.0), 0.0), obstacles.center, 0.0, terrain_min_gap, taken, rng, 30, _inside)
	var kinds: Array[TerrainData] = []
	var first: int = rng.randi() % terrains.size()
	for i in centers.size():
		var kind: TerrainData = _zone.terrain if _zone != null and _zone.terrain != null else terrains[(first + i) % terrains.size()]
		kinds.append(kind)
		var patch: TerrainPatch = TerrainPatch.new()
		add_child(patch)
		_map_nodes.append(patch)
		# 바닥(Floor) 바로 위, 플레이어·적·장애물 아래에 그린다.
		move_child(patch, $Floor.get_index() + 1 + i)
		patch.position = centers[i]
		patch.setup(kind, terrain_radius)
	_terrain.set_zones(centers, kinds, terrain_radius)


func _inside(p: Vector2) -> bool:
	return RoomShape.contains(_shape, p, SHAPE_MARGIN)


func _on_zone_changed(zone: RoomZone) -> void:
	_zone = zone
	pool.zone = zone
	($Floor.material as ShaderMaterial).set_shader_parameter("zone_tint", zone.tint if zone != null else Color.WHITE)
	# 벽은 바닥보다 약하게 같은 색을 입힌다(지역 느낌만).
	room_walls.modulate = Color.WHITE.lerp(zone.tint, wall_tint_mix) if zone != null else Color.WHITE
