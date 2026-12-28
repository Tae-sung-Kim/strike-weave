class_name DepthRules
extends RefCounted
# 순수 함수: 높이가 있는 장애물 뒤(위쪽)에 선 대상이 가려지는가.

## 바닥 가운데 base, 반지름 radius, 높이 height(px)인 장애물이 point에 선 몸(반지름 body)을 가리는가.
static func hides(base: Vector2, radius: float, height: float, point: Vector2, body: float = 8.0) -> bool:
	if point.y >= base.y or absf(point.x - base.x) >= radius + body:
		return false
	return point.y + body > base.y - radius - height
