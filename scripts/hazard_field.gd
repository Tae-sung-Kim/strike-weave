class_name HazardField
extends RefCounted
# 책임: 이번 방의 물웅덩이들(원). 어떤 자리의 이동 속도 배율을 돌려준다. Arena가 만들어 플레이어·적 풀에 넣고, 방이 바뀌면 set_zones로 내용만 갈아 끼운다.

## 목적지가 웅덩이 가장자리에서 이 거리(px) 안이면 웅덩이를 피해 돌지 않고 곧장 들어간다(웅덩이 안에서 버티는 플레이어를 막지 못하게).
const GOAL_MARGIN: float = 24.0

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


## dir 방향으로 look 앞이 웅덩이 안이면 웅덩이 가장자리를 따라 도는 방향(접선)으로 바꾼다. 이미 웅덩이 안이거나 앞이 비었거나 목적지(pos + dir)가 웅덩이 안·가장자리 근처면 dir 그대로.
func steer(pos: Vector2, dir: Vector2, look: float) -> Vector2:
	return steer_around(pos, dir, look, centers, radius)


static func steer_around(pos: Vector2, dir: Vector2, look: float, zone_centers: Array[Vector2], zone_radius: float) -> Vector2:
	if dir == Vector2.ZERO:
		return dir
	var probe: Vector2 = pos + dir.normalized() * look
	for c in zone_centers:
		# 목적지(dir 끝)가 웅덩이 안이거나 가장자리 근처면 피하지 않는다: 플레이어가 웅덩이에 들어가도 쫓아 들어와야 한다.
		if pos.distance_to(c) <= zone_radius or probe.distance_to(c) > zone_radius or (pos + dir).distance_to(c) <= zone_radius + GOAL_MARGIN:
			continue
		var tangent: Vector2 = (pos - c).orthogonal().normalized()
		if tangent.dot(dir) < 0.0:
			tangent = -tangent
		return tangent * dir.length()
	return dir
