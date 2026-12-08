class_name ShadowZone
extends RefCounted
# 순수 함수: 그림자(같은 반지름 원들) 안에 점이 있는지, 그림자 안에서 공격이 빗나가는지.


## point가 centers 중 하나의 반지름 radius 안에 있나(경계 포함).
static func covers(point: Vector2, centers: Array[Vector2], radius: float) -> bool:
	for c in centers:
		if point.distance_to(c) <= radius:
			return true
	return false


## 그림자 안이고 roll(0~1 난수)이 miss_chance 아래면 빗나감.
static func missed(in_shadow: bool, miss_chance: float, roll: float) -> bool:
	return in_shadow and roll < miss_chance
