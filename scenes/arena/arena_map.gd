extends RefCounted
# 책임: Arena의 웨이브마다 바뀌는 지도(기둥·나무·속성 지형) 놓기. 설정과 상태는 Arena(a)가 가진다.

const WATER: TerrainData = preload("res://data/terrain/water.tres")
## 배치 틀을 다시 뽑는 횟수와 방마다 바라는 최소 기둥 수.
const PATTERN_TRIES: int = 12
const MIN_PILLARS: int = 3

var a: Arena


func _init(arena: Arena) -> void:
	a = arena


## 기둥과 나무를 놓는다(손으로 만든 배치 > 무작위 > 고정 위치). 플레이어가 서 있는 자리는 비우고, 나무 그림자는 ShadowField에 넣는다. first_room = 판의 첫 방(나무 없이 단순하게).
func place_obstacles(first_room: bool = false) -> void:
	if a.obstacles == null:
		return
	var pillar_positions: Array[Vector2] = a.obstacles.positions
	var tree_positions: Array[Vector2] = a.obstacles.tree_positions
	if not a.obstacles.patterns.is_empty():
		var pattern: ObstaclePattern
		var flip_x: bool
		var flip_y: bool
		# 방 모양과 플레이어 자리 때문에 기둥이 거의 다 빠지는 배치면 다시 뽑는다.
		for attempt in PATTERN_TRIES:
			pattern = a.obstacles.patterns.pick_random()
			flip_x = randf() < 0.5
			flip_y = randf() < 0.5
			pillar_positions = []
			for p in pattern.pillars:
				pillar_positions.append(ObstaclePattern.flipped(p, a.obstacles.area, flip_x, flip_y))
			pillar_positions = pillar_positions.filter(_is_free)
			if pillar_positions.size() >= MIN_PILLARS:
				break
		# 금 간 기둥(앞에서부터 cracked_count개)이 늘 같은 자리가 아니게.
		pillar_positions.shuffle()
		tree_positions = ([ObstaclePattern.flipped(pattern.tree, a.obstacles.area, flip_x, flip_y)] as Array[Vector2]).filter(_is_free)
	elif a.obstacles.randomize_positions:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		var taken: Array[Vector2] = [a.player.global_position]
		pillar_positions = ObstaclePlacer.place(rng.randi_range(a.obstacles.pillar_count, maxi(a.obstacles.pillar_count, a.obstacles.pillar_count_max)), a.obstacles.area, a.obstacles.center, a.obstacles.center_clear, a.obstacles.min_gap, taken, rng, 30, a.inside)
		taken.append_array(pillar_positions)
		tree_positions = ObstaclePlacer.place(rng.randi_range(a.obstacles.tree_count, maxi(a.obstacles.tree_count, a.obstacles.tree_count_max)), a.obstacles.area, a.obstacles.center, a.obstacles.center_clear, a.obstacles.min_gap, taken, rng, 30, a.inside)
	if first_room:
		tree_positions = []
	if a.pillar_scene != null:
		for i in pillar_positions.size():
			var pillar: Pillar = a.pillar_scene.instantiate() as Pillar
			a.bodies.add_child(pillar)
			a.map_nodes.append(pillar)
			pillar.position = pillar_positions[i]
			pillar.setup(a.obstacles.radius, i < a.obstacles.cracked_count)
	var centers: Array[Vector2] = []
	var trees: Array[TreeObstacle] = []
	if a.tree_scene != null:
		for pos in tree_positions:
			var tree: TreeObstacle = a.tree_scene.instantiate() as TreeObstacle
			a.bodies.add_child(tree)
			a.map_nodes.append(tree)
			tree.position = pos
			tree.setup(a.obstacles.tree_radius, a.obstacles.shadow_offset, a.obstacles.shadow_radius)
			trees.append(tree)
			centers.append(pos + a.obstacles.shadow_offset)
	a.shadows.set_zones(centers, a.obstacles.shadow_radius, a.obstacles.shadow_miss_chance)
	a.hazards.set_trees(trees)


## 방 안이고 플레이어 바로 옆이 아닌 자리인가.
func _is_free(p: Vector2) -> bool:
	return a.inside(p) and p.distance_to(a.player.global_position) >= a.obstacles.player_clear


## 속성 지형을 무작위로 놓고(바닥에 칠함) TerrainField를 갈아 끼운다. 종류는 돌아가며 쓴다. 첫 방이 아니면 가끔 물 지형이 하나 더 나온다.
func place_terrain(first_room: bool = false) -> void:
	if a.terrains.is_empty() or a.obstacles == null:
		return
	if not RunManager.mode().map_terrain:
		a.terrain.set_zones([], [] as Array[TerrainData], a.terrain_radius)
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	# 지형은 장애물·나무 뒤에 놓아 겹치지 않게 한다(지형 위 글자가 가려지지 않게).
	var taken: Array[Vector2] = [a.player.global_position]
	for n in a.map_nodes:
		taken.append((n as Node2D).position)
	var count: int = rng.randi_range(a.terrain_count_min, maxi(a.terrain_count_min, a.terrain_count_max))
	var extra_water: bool = not first_room and a.zone != null and a.zone.element != &"water" and rng.randf() < a.obstacles.water_chance
	if extra_water:
		count += 1
	var area: Rect2 = a.obstacles.area.grow_individual(-(a.terrain_radius - 24.0), 0.0, -(a.terrain_radius - 24.0), 0.0)
	var centers: Array[Vector2] = ObstaclePlacer.place(count, area, a.obstacles.center, 0.0, a.terrain_min_gap, taken, rng, 200, a.inside)
	# 좁은 방에서 기둥과 떨어진 자리가 없으면 간격을 줄여 가며 하나는 꼭 놓는다(지역 지형이 빠지지 않게).
	var gap: float = a.terrain_min_gap
	while centers.is_empty() and gap > 1.0:
		gap *= 0.75
		centers = ObstaclePlacer.place(1, area, a.obstacles.center, 0.0, gap, taken, rng, 200, a.inside)
	var kinds: Array[TerrainData] = []
	var first: int = rng.randi() % a.terrains.size()
	for i in centers.size():
		var kind: TerrainData = a.zone.terrain if a.zone != null and a.zone.terrain != null else a.terrains[(first + i) % a.terrains.size()]
		if extra_water and i > 0 and i == centers.size() - 1:
			kind = WATER
		kinds.append(kind)
		var patch: TerrainPatch = TerrainPatch.new()
		a.add_child(patch)
		a.map_nodes.append(patch)
		# 바닥(Floor) 바로 위, 플레이어·적·장애물 아래에 그린다.
		a.move_child(patch, a.get_node("Floor").get_index() + 1 + i)
		patch.position = centers[i]
		patch.setup(kind, a.terrain_radius)
	a.terrain.set_zones(centers, kinds, a.terrain_radius)


## 보스가 지금 지역의 속성 지형을 at에 깐다(그림과 판정). seconds 뒤 둘 다 사라진다. 지역에 지형이 없으면 아무것도 안 한다.
func drop_patch(at: Vector2, seconds: float) -> void:
	if a.zone == null or a.zone.terrain == null:
		return
	var kind: TerrainData = a.zone.terrain
	if a.terrain.radius <= 0.0:
		a.terrain.radius = a.terrain_radius
	var patch: TerrainPatch = TerrainPatch.new()
	a.add_child(patch)
	a.map_nodes.append(patch)
	a.move_child(patch, a.get_node("Floor").get_index() + 1)
	patch.position = at
	patch.setup(kind, a.terrain.radius)
	a.terrain.add_zone(at, kind)
	# 일시정지 중에는 시간이 가지 않게 process_always를 끈다(다른 타이머와 같다).
	a.get_tree().create_timer(seconds, false).timeout.connect(_expire_patch.bind(at, kind, patch))


## 보스 지형 시간이 끝났다. 그 전에 아레나가 사라졌으면(다시 하기·메인으로) 아무것도 하지 않는다. 웨이브가 바뀌어 지도가 지워졌으면 patch는 이미 없다(판정 목록도 그때 새로 채워진다).
## patch는 형을 안 쓴다(아레나와 같이 사라진 노드를 형 있는 인자로 받으면 엔진이 변환 오류를 낸다).
func _expire_patch(at: Vector2, kind: TerrainData, patch) -> void:
	if not is_instance_valid(a):
		return
	# 지운 노드가 목록에 남으면 다음 웨이브의 지도 갱신이 지워진 노드를 건드려 오류가 난다.
	a.map_nodes.erase(patch)
	if is_instance_valid(patch):
		# 바닥 반응으로 바뀌어 있을 수 있어 지금 종류로 뺀다.
		kind = patch.kind
	# 증기로 이미 빠져 있으면 같은 자리의 다른 지형을 지우지 않게 건너뛴다.
	if not is_instance_valid(patch) or not patch.vanished:
		a.terrain.remove_zone(at, kind)
	if is_instance_valid(patch):
		patch.queue_free()
