class_name StatusMarks
extends Node2D
# 책임: 적 발밑 상태 효과 표시(출혈 빨간 원, 빙결 하늘색 원)와 빙결 중 몸 색. 그림만, 상태는 Enemy의 StatusTracker.

## 빙결 중 몸(Body.self_modulate) 색. Enemy 씬에서 연결한다.
@export var body: CanvasItem
@export var bleed_color: Color = Color(1.0, 0.25, 0.25, 0.9)
@export var chill_color: Color = Color(0.5, 0.85, 1.0, 0.9)
@export var chill_body_tint: Color = Color(0.7, 0.85, 1.0)
@export var radius: float = 9.0
## 둘 다 걸렸을 때 두 번째 원 반지름 차이.
@export var ring_gap: float = 3.0
@export var ring_width: float = 1.0
@export var points: int = 16
## 발밑(원점 기준 아래).
@export var foot_offset: Vector2 = Vector2(0, 6)

var _bleed: Line2D
var _chill: Line2D


func _ready() -> void:
	_bleed = _make_ring(bleed_color, radius)
	_chill = _make_ring(chill_color, radius + ring_gap)
	show_state(false, false, 1.0)


## size = 적 크기 배율(큰 적은 원도 크게).
func show_state(bleeding: bool, chilled: bool, size: float) -> void:
	scale = Vector2.ONE * size
	_bleed.visible = bleeding
	_chill.visible = chilled
	body.self_modulate = chill_body_tint if chilled else Color.WHITE


func _make_ring(color: Color, r: float) -> Line2D:
	var ring: Line2D = Line2D.new()
	ring.width = ring_width
	ring.default_color = color
	ring.closed = true
	var pts: PackedVector2Array = []
	for i in points:
		# 납작한 타원(바닥에 깔린 느낌).
		var v: Vector2 = Vector2.from_angle(TAU * i / points) * r
		pts.append(Vector2(v.x, v.y * 0.4) + foot_offset)
	ring.points = pts
	add_child(ring)
	return ring
