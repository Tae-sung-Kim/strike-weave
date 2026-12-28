class_name RoomPick
extends RefCounted
# 순수 함수: 다음 방의 속성 지역을 뽑는다.


## 지금 지역(current)과 다른 지역을 하나 무작위로. 후보가 없으면 첫 지역(없으면 null).
static func next_zone(zones: Array[RoomZone], current: RoomZone, rng: RandomNumberGenerator) -> RoomZone:
	var pool: Array[RoomZone] = []
	for z in zones:
		if z != null and z != current:
			pool.append(z)
	if pool.is_empty():
		return zones[0] if not zones.is_empty() else null
	return pool[rng.randi() % pool.size()]
