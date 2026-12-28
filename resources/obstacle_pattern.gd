class_name ObstaclePattern
extends Resource
# 손으로 만든 장애물 배치 하나(기둥 자리와 나무 자리, 아레나 좌표). 놓을 때 무작위로 좌우·상하를 뒤집는다(ObstacleLayout.area 가운데 기준).

@export var pillars: PackedVector2Array = []
@export var tree: Vector2 = Vector2.ZERO


## area 가운데를 기준으로 뒤집은 자리.
static func flipped(p: Vector2, area: Rect2, flip_x: bool, flip_y: bool) -> Vector2:
	var mid: Vector2 = area.get_center() * 2.0
	return Vector2(mid.x - p.x if flip_x else p.x, mid.y - p.y if flip_y else p.y)
