class_name ObstaclePlacer
extends RefCounted
# 순수 함수: 장애물을 판마다 무작위로 놓는다. 영역 안, 가운데(플레이어 시작) 비우기, 서로 간격 지키기.


## count개의 위치. 조건을 못 맞추면(영역이 좁음) 맞춘 만큼만 돌려준다. taken = 이미 놓인 위치(간격 계산에 포함).
static func place(count: int, area: Rect2, center: Vector2, center_clear: float, min_gap: float, taken: Array[Vector2], rng: RandomNumberGenerator, tries: int = 30, allowed: Callable = Callable()) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in maxi(0, count):
		for t in tries:
			var p: Vector2 = Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
			if p.distance_to(center) < center_clear:
				continue
			if allowed.is_valid() and not allowed.call(p):
				continue
			if _too_close(p, taken, min_gap) or _too_close(p, out, min_gap):
				continue
			out.append(p)
			break
	return out


static func _too_close(p: Vector2, others: Array[Vector2], gap: float) -> bool:
	for o in others:
		if p.distance_to(o) < gap:
			return true
	return false
