class_name HazardField
extends RefCounted
# 책임: 이번 방의 물웅덩이들(원). 어떤 자리의 이동 속도 배율을 돌려준다. Arena가 만들어 플레이어·적 풀에 넣고, 방이 바뀌면 set_zones로 내용만 갈아 끼운다.

var centers: Array[Vector2] = []
var radius: float = 0.0
var slow: float = 0.0


## point의 이동 속도 배율(웅덩이 안이면 1 - slow, 아니면 1).
func speed_scale_at(point: Vector2) -> float:
	return scale_for(point, centers, radius, slow)


static func scale_for(point: Vector2, zone_centers: Array[Vector2], zone_radius: float, zone_slow: float) -> float:
	for c in zone_centers:
		if point.distance_to(c) <= zone_radius:
			return 1.0 - zone_slow
	return 1.0


func set_zones(zone_centers: Array[Vector2], zone_radius: float, zone_slow: float) -> void:
	centers = zone_centers
	radius = zone_radius
	slow = zone_slow
