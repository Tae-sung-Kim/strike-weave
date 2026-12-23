class_name RoomShape
extends RefCounted
# 순수 함수: 방 모양(볼록 다각형)에서 벽이 될 부분, 안쪽 판정, 가장자리 스폰 지점을 계산한다. points가 3개 미만이면 모양 없음(기본 직사각형).


static func has_shape(points: PackedVector2Array) -> bool:
	return points.size() >= 3


## bounds 안에서 모양 밖인 부분(벽 덩어리 다각형들).
static func wall_polygons(bounds: Rect2, points: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if not has_shape(points):
		return out
	# 바깥 사각형에서 모양을 빼면 구멍 난 고리가 되므로, 4등분한 칸마다 빼서 구멍 없는 조각으로 만든다(모양이 중심을 포함해야 함).
	var mid: Vector2 = bounds.get_center()
	for quad in [Rect2(bounds.position, mid - bounds.position), Rect2(Vector2(mid.x, bounds.position.y), Vector2(bounds.end.x - mid.x, mid.y - bounds.position.y)), Rect2(Vector2(bounds.position.x, mid.y), Vector2(mid.x - bounds.position.x, bounds.end.y - mid.y)), Rect2(mid, bounds.end - mid)]:
		var q: Rect2 = quad
		var rect: PackedVector2Array = PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)])
		for poly in Geometry2D.clip_polygons(rect, points):
			out.append(poly)
	return out


## p가 모양 안쪽이고 가장자리에서 margin(px) 이상 떨어져 있나. 모양이 없으면 항상 true.
static func contains(points: PackedVector2Array, p: Vector2, margin: float = 0.0) -> bool:
	if not has_shape(points):
		return true
	if not Geometry2D.is_point_in_polygon(p, points):
		return false
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < margin:
			return false
	return true


## 모양 가장자리를 따라 무작위 한 점을 고르고 중심 쪽으로 inset(px) 들여 놓는다(적 스폰용).
static func edge_point(points: PackedVector2Array, inset: float, rng: RandomNumberGenerator) -> Vector2:
	var total: float = 0.0
	for i in points.size():
		total += points[i].distance_to(points[(i + 1) % points.size()])
	var pick: float = rng.randf() * total
	var center: Vector2 = Vector2.ZERO
	for p in points:
		center += p
	center /= points.size()
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var len: float = a.distance_to(b)
		if pick <= len or i == points.size() - 1:
			var on_edge: Vector2 = a.lerp(b, clampf(pick / maxf(len, 0.001), 0.0, 1.0))
			return on_edge + on_edge.direction_to(center) * inset
		pick -= len
	return center


## 모양이 바뀌어 p가 벽 밖(또는 가장자리 margin 안)에 갇혔으면 모양 중심 쪽으로 끌어당긴 안쪽 점, 이미 안이면 p 그대로.
static func pull_inside(points: PackedVector2Array, p: Vector2, margin: float) -> Vector2:
	if contains(points, p, margin):
		return p
	var center: Vector2 = Vector2.ZERO
	for q in points:
		center += q
	center /= points.size()
	for i in range(1, 21):
		var q: Vector2 = p.lerp(center, i / 20.0)
		if contains(points, q, margin):
			return q
	return center
