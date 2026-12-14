class_name MouseMover
extends Node2D
# 책임: 마우스 이동 목적지(누르는 동안 커서로 갱신, 도착·막힘·clear 시 지움)와 목적지 표시 원.
# 실제 이동(velocity, move_and_slide)은 Player가 한다. 위치는 Player가 인자로 넘긴다.

## 목적지에 이만큼(px) 가까워지면 멈춘다.
@export var arrive_distance: float = 3.0
## 목적지 쪽 실제 속도가 speed × 이 비율보다 작으면 벽에 막힌 것으로 보고 멈춘다.
@export var blocked_ratio: float = 0.1
@export var marker_radius: float = 5.0
@export var marker_color: Color = Color(0.6, 1.0, 0.6, 0.9)
@export var marker_time: float = 0.35
@export var marker_points: int = 12

var _target: Vector2 = Vector2.ZERO
var _has_target: bool = false
var _marker: Line2D
var _marker_tween: Tween


func _ready() -> void:
	_marker = Line2D.new()
	# 플레이어를 따라 움직이지 않게 한다.
	_marker.top_level = true
	_marker.width = 1.0
	_marker.default_color = marker_color
	_marker.closed = true
	for i in marker_points:
		_marker.add_point(Vector2.from_angle(TAU * i / marker_points) * marker_radius)
	_marker.hide()
	add_child(_marker)


## 이번 프레임 이동 방향(길이 1 또는 0). from = 플레이어 위치, cursor = 마우스 월드 위치. 패드 스틱이 기울어 있으면 그 방향이 먼저.
func read_direction(from: Vector2, cursor: Vector2) -> Vector2:
	# 패드 왼쪽 스틱: 기울이면 직접 걷고 클릭 목적지는 지운다.
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stick != Vector2.ZERO:
		_has_target = false
		return stick.normalized()
	if Input.is_action_pressed("move_to"):
		_target = cursor
		_has_target = true
		if Input.is_action_just_pressed("move_to"):
			_show_marker(cursor)
	if not _has_target:
		return Vector2.ZERO
	var to_target: Vector2 = _target - from
	# shortcut: 직선 이동만 한다. 장애물이 생기면 NavigationAgent2D를 검토한다.
	if to_target.length() <= arrive_distance:
		_has_target = false
		return Vector2.ZERO
	return to_target.normalized()


## 실제로 걷고 있는지 돌려준다. 벽에 막혀 거의 못 갔으면 목적지를 지운다(벽을 따라 미끄러지면 계속 간다).
## move_velocity = 넉백을 뺀 실제 속도.
func update_blocked(direction: Vector2, move_velocity: Vector2, speed: float) -> bool:
	if direction == Vector2.ZERO:
		return false
	var moving: bool = move_velocity.dot(direction) > speed * blocked_ratio
	if not moving:
		_has_target = false
	return moving


func clear() -> void:
	_has_target = false


func _show_marker(at: Vector2) -> void:
	if _marker_tween != null and _marker_tween.is_valid():
		_marker_tween.kill()
	_marker.global_position = at
	_marker.scale = Vector2.ONE
	_marker.modulate.a = 1.0
	_marker.show()
	_marker_tween = create_tween()
	_marker_tween.tween_property(_marker, "scale", Vector2.ONE * 0.3, marker_time)
	_marker_tween.parallel().tween_property(_marker, "modulate:a", 0.0, marker_time)
	_marker_tween.tween_callback(_marker.hide)
