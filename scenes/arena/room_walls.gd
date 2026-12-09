class_name RoomWalls
extends StaticBody2D
# 책임: 방 모양 밖을 막는 벽 덩어리(충돌 + 색 다각형, 4등분 조각이라 이음매 선은 그리지 않는다). Arena가 웨이브마다 set_shape로 갈아 끼운다. 그림은 도형이라 외부 그림 없음.

@export var wall_color: Color = Color(0.35, 0.35, 0.4)

var _nodes: Array[Node] = []


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0


## points가 3개 미만이면 벽을 모두 지운다(기본 직사각형).
func set_shape(bounds: Rect2, points: PackedVector2Array) -> void:
	for n in _nodes:
		n.queue_free()
	_nodes.clear()
	for poly in RoomShape.wall_polygons(bounds, points):
		var body: CollisionPolygon2D = CollisionPolygon2D.new()
		body.polygon = poly
		var visual: Polygon2D = Polygon2D.new()
		visual.polygon = poly
		visual.color = wall_color
		add_child(body)
		add_child(visual)
		_nodes.append(body)
		_nodes.append(visual)
