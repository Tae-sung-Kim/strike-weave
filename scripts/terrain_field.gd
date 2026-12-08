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
