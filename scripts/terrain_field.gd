class_name TerrainField
extends RefCounted
# 책임: 이번 판 맵의 속성 지형들(원). 어떤 자리에서 공격 속성에 걸리는 배율을 돌려준다. Arena가 만들어 플레이어 시전·플레이어 체력에 넣는다.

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


## point에서 tags 속성으로 공격할 때 배율(지형이 없으면 1).
func multiplier_at(point: Vector2, tags: Array[StringName]) -> float:
	var terrain: TerrainData = terrain_at(point)
	return 1.0 if terrain == null else TerrainRules.multiplier(tags, terrain)


## 지형들을 새로 정한다(같은 객체를 쥔 쪽이 그대로 새 값을 본다).
func set_zones(zone_centers: Array[Vector2], zone_kinds: Array[TerrainData], zone_radius: float) -> void:
	centers = zone_centers
	kinds = zone_kinds
	radius = zone_radius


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
