class_name TerrainField
extends RefCounted
# 책임: 이번 판 맵의 속성 지형들(원). 어떤 자리의 지형 효과를 돌려준다. Arena가 만들어 플레이어 체력과 적 풀에 넣는다.

var centers: Array[Vector2] = []
var kinds: Array[TerrainData] = []
var radius: float = 0.0


func _init(zone_centers: Array[Vector2] = [], zone_kinds: Array[TerrainData] = [], zone_radius: float = 0.0) -> void:
	centers = zone_centers
	kinds = zone_kinds
	radius = zone_radius


## 그 자리의 지형(가장 가까운 중심, 없으면 null).
func terrain_at(point: Vector2) -> TerrainData:
	var best: TerrainData = null
	var best_dist: float = radius
	for i in centers.size():
		var d: float = point.distance_to(centers[i])
		if d <= best_dist:
			best_dist = d
			best = kinds[i]
	return best


## 지형들을 새로 정한다(같은 객체를 쥔 쪽이 그대로 새 값을 본다).
func set_zones(zone_centers: Array[Vector2], zone_kinds: Array[TerrainData], zone_radius: float) -> void:
	centers = zone_centers
	kinds = zone_kinds
	radius = zone_radius


## 지형 하나를 더한다(보스가 깐 임시 지형).
func add_zone(center: Vector2, kind: TerrainData) -> void:
	centers.append(center)
	kinds.append(kind)


## add_zone으로 더한 지형을 뺀다(없으면 아무 일도 없다).
func remove_zone(center: Vector2, kind: TerrainData) -> void:
	for i in centers.size():
		if centers[i] == center and kinds[i] == kind:
			centers.remove_at(i)
			kinds.remove_at(i)
			return


## point에서 적에게 상태를 거는 지형(아니면 null). immune_tag와 같은 속성이면 null.
func status_terrain_at(point: Vector2, immune_tag: StringName = &"") -> TerrainData:
	var terrain: TerrainData = terrain_at(point)
	if terrain == null or terrain.enemy_status == null or (immune_tag != &"" and immune_tag == terrain.tag):
		return null
	return terrain


## point에서 밀림이 줄어드는 빠르기 배율(1 = 그대로, 빙판이면 작다). immune_tag와 같은 속성이면 1.
func brake_scale_at(point: Vector2, immune_tag: StringName = &"") -> float:
	var terrain: TerrainData = terrain_at(point)
	if terrain == null or (immune_tag != &"" and immune_tag == terrain.tag):
		return 1.0
	return 1.0 - terrain.slide


## point에 서 있을 때 burn_interval마다 입는 화상 비율(지형이 없거나 화상이 없으면 0). immune_tag(적의 속성)와 지형 속성이 같으면 0.
func burn_percent_at(point: Vector2, immune_tag: StringName = &"") -> float:
	var terrain: TerrainData = terrain_at(point)
	if terrain == null or (immune_tag != &"" and immune_tag == terrain.tag):
		return 0.0
	return terrain.burn_percent


## point 지형의 화상 간격(초). 지형이 없으면 1.
func burn_interval_at(point: Vector2) -> float:
	var terrain: TerrainData = terrain_at(point)
	return 1.0 if terrain == null else maxf(0.1, terrain.burn_interval)


## point에서의 이동 속도 배율(1 = 그대로). immune_tag(적의 속성)와 지형 속성이 같으면 1.
func speed_scale_at(point: Vector2, immune_tag: StringName = &"") -> float:
	var terrain: TerrainData = terrain_at(point)
	if terrain == null or (immune_tag != &"" and immune_tag == terrain.tag):
		return 1.0
	return 1.0 - terrain.slow


## point 지형의 감전 지형이면 그 지형(아니면 null). immune_tag와 같은 속성이면 null.
func shock_terrain_at(point: Vector2, immune_tag: StringName = &"") -> TerrainData:
	var terrain: TerrainData = terrain_at(point)
	if terrain == null or terrain.shock_interval <= 0.0 or (immune_tag != &"" and immune_tag == terrain.tag):
		return null
	return terrain


## point가 독 지형이면 그 지형(아니면 null). immune_tag와 같은 속성이면 null.
func poison_terrain_at(point: Vector2, immune_tag: StringName = &"") -> TerrainData:
	var terrain: TerrainData = terrain_at(point)
	if terrain == null or terrain.poison_percent <= 0.0 or (immune_tag != &"" and immune_tag == terrain.tag):
		return null
	return terrain


## point에서 받는 대미지 배율(1 = 그대로, 땅 균열이면 1 + vulnerable). immune_tag와 같은 속성이면 1.
func damage_taken_scale_at(point: Vector2, immune_tag: StringName = &"") -> float:
	var terrain: TerrainData = terrain_at(point)
	if terrain == null or terrain.vulnerable <= 0.0 or (immune_tag != &"" and immune_tag == terrain.tag):
		return 1.0
	return 1.0 + terrain.vulnerable


## point에서 밀리는 속도 벡터(지형 중심에서 바깥쪽, 중심이면 0). immune_tag와 같은 속성이거나 밀지 않는 지형이면 0.
func push_at(point: Vector2, immune_tag: StringName = &"") -> Vector2:
	var best: int = -1
	var best_dist: float = radius
	for i in centers.size():
		var d: float = point.distance_to(centers[i])
		if d <= best_dist:
			best_dist = d
			best = i
	if best < 0 or kinds[best].push <= 0.0 or best_dist < 1.0 or (immune_tag != &"" and immune_tag == kinds[best].tag):
		return Vector2.ZERO
	return (point - centers[best]).normalized() * kinds[best].push
