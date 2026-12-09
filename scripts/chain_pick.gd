class_name ChainPick
extends RefCounted
# 순수 함수: 번개 사슬이 튈 대상 고르기.


## origin에서 max_range 안에 있는 points 중 가까운 순으로 최대 count개의 인덱스. 원점과 같은 자리(거리 0)도 포함한다(호출하는 쪽이 원래 대상은 빼고 넘긴다).
static func nearest(origin: Vector2, points: Array[Vector2], count: int, max_range: float) -> Array[int]:
	var order: Array[int] = []
	for i in points.size():
		if origin.distance_to(points[i]) <= max_range:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return origin.distance_squared_to(points[a]) < origin.distance_squared_to(points[b]))
	return order.slice(0, maxi(0, count))
