class_name Shield
extends RefCounted
# 순수 함수: 방패가 이 공격을 막는가. 방패는 적이 바라보는 쪽(facing) 앞 arc_deg 범위.


## to_attacker = 적 → 공격 출발점. 그 방향이 앞 부채꼴 안이면 막는다. arc_deg 0 이하 = 방패 없음.
static func blocks(facing: Vector2, to_attacker: Vector2, arc_deg: float) -> bool:
	if arc_deg <= 0.0 or facing == Vector2.ZERO or to_attacker == Vector2.ZERO:
		return false
	return absf(facing.angle_to(to_attacker)) <= deg_to_rad(arc_deg) / 2.0


## 이 타격이 방패를 깨는가(깨는 태그가 있으면).
static func breaks(tags: Array[StringName], break_tags: Array[StringName]) -> bool:
	for t in break_tags:
		if t != &"" and tags.has(t):
			return true
	return false


## 방패가 바라보는 방향(라디안)을 목표 쪽으로 max_speed_deg(도/초)까지만 돌린다. 0 이하 = 즉시 돌아본다.
static func turn(current: float, target: float, max_speed_deg: float, delta: float) -> float:
	if max_speed_deg <= 0.0:
		return target
	return rotate_toward(current, target, deg_to_rad(max_speed_deg) * delta)
