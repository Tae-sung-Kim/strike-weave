class_name LightRays
extends Control
# 책임: 가운데에서 퍼지는 빛줄기(삼각형 여러 개)를 _draw로 그리고 천천히 돌린다. 레벨업 화면 제목 뒤.
# 멈춘 동안에도 돈다(부모 화면이 PROCESS_MODE_ALWAYS).

@export var ray_count: int = 12
@export var ray_length: float = 220.0
## 빛줄기 하나의 폭(라디안)과 색(가운데 색 → 끝은 투명).
@export var ray_width: float = 0.12
@export var ray_color: Color = Color(1.0, 0.86, 0.5, 0.35)
## 초당 회전(라디안).
@export var spin_speed: float = 0.4

var _angle: float = 0.0
## 매 프레임 새로 만들지 않게 한 번 만들어 두고 고쳐 쓴다.
var _points: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _colors: PackedColorArray = PackedColorArray()


func _ready() -> void:
	_colors = PackedColorArray([ray_color, Color(ray_color, 0.0), Color(ray_color, 0.0)])
	# 숨겨진 동안은 돌리지 않는다.
	visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_angle = wrapf(_angle + spin_speed * delta, 0.0, TAU)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size / 2.0
	for i in ray_count:
		var a: float = _angle + TAU * i / ray_count
		_points[0] = center
		_points[1] = center + Vector2.from_angle(a - ray_width) * ray_length
		_points[2] = center + Vector2.from_angle(a + ray_width) * ray_length
		draw_polygon(_points, _colors)
