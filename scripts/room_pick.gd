class_name RoomPick
extends RefCounted
# 순수 함수: 문 선택에 보일 지역을 뽑는다.


## zones에서 서로 다른 지역 count개를 무작위로(zones가 적으면 있는 만큼).
static func options(zones: Array[RoomZone], count: int, rng: RandomNumberGenerator) -> Array[RoomZone]:
	var pool: Array[RoomZone] = []
	for z in zones:
		if z != null:
			pool.append(z)
	var out: Array[RoomZone] = []
	while out.size() < count and not pool.is_empty():
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


## 지금 지역(current)과 다른 지역을 하나 무작위로. 후보가 없으면 첫 지역(없으면 null).
static func next_zone(zones: Array[RoomZone], current: RoomZone, rng: RandomNumberGenerator) -> RoomZone:
	var pool: Array[RoomZone] = []
	for z in zones:
		if z != null and z != current:
			pool.append(z)
	if pool.is_empty():
		return zones[0] if not zones.is_empty() else null
	return pool[rng.randi() % pool.size()]
