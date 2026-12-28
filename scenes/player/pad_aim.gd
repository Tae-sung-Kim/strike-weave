class_name PadAim
extends Node
# 책임: 게임패드 조준(키보드 이동 방식이면 마우스가 가만히 있을 때 자동 조준도). 마지막에 쓴 장치(패드/마우스)를 기억하고, 패드면 오른쪽 스틱 각도(놓으면 마지막 각도 유지)로 조준점을 만든다. 스틱을 건드리지 않으면 가까운 적을 자동 조준한다.

## 스틱 방향에 적이 없을 때 패드 조준점까지의 거리(px, 비·폭발 같은 지점 스킬용).
@export var aim_distance: float = 90.0
## 스틱 방향에서 이 각도(도) 안에 적이 있으면 가장 가까운 적까지의 거리에 조준점을 둔다(방향은 스틱 그대로, 멀리 있는 적에게도 떨어뜨릴 수 있게).
@export var stick_cone_deg: float = 12.0
## 패드로 보는 최소 스틱 기울기(떨림으로 장치가 바뀌지 않게).
@export_range(0.1, 1.0) var activate_threshold: float = 0.5
## 패드로 조준할 때 이 거리(px) 안의 가장 가까운 적을 자동으로 겨눈다(오른쪽 스틱을 기울이면 그 방향이 우선).
@export var auto_range: float = 360.0
## 키보드 이동 방식(방향 키 설정)이면 마우스를 이 시간(초)보다 오래 안 움직였을 때 가까운 적을 자동으로 겨눈다. 마우스를 움직이면 다시 마우스 조준.
@export var mouse_hold_time: float = 1.2

var active: bool = false
var _angle: float = 0.0
var _was_active: bool = false
var _mouse_moved_msec: int = -1000000
## 적 위치 목록(매 프레임 새로 만들지 않게 다시 쓴다).
var _points: Array[Vector2] = []


func _input(event: InputEvent) -> void:
	var next: bool = active
	if event is InputEventMouseMotion and event.relative.length() > 1.0:
		_mouse_moved_msec = Time.get_ticks_msec()
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) >= activate_threshold):
		next = true
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 1.0):
		next = false
	if next != active:
		active = next
		Events.input_device_changed.emit(active)


## 이번 프레임 조준점. from = 플레이어 위치, mouse = 마우스 월드 위치, last_angle = 지금 조준 각도(패드로 막 바꿨을 때 이어 가기).
func point(from: Vector2, mouse: Vector2, last_angle: float) -> Vector2:
	if not active:
		_was_active = false
		return _keyboard_auto_point(from, mouse)
	if not _was_active:
		_was_active = true
		_angle = last_angle
	var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick != Vector2.ZERO:
		_angle = stick.angle()
		return from + Vector2.from_angle(_angle) * distance_toward(from, _angle, _enemy_points())
	# 스틱을 안 건드리면 가까운 적을 자동으로 겨눈다(근접·원거리·지점 스킬 모두 이 점을 쓴다). 적이 없으면 마지막 각도.
	var target: Variant = nearest_point(from, _enemy_points(), auto_range)
	if target != null:
		_angle = (target - from).angle()
		return target
	return from + Vector2.from_angle(_angle) * aim_distance


## 키보드 이동 방식에서 마우스가 가만히 있으면 가까운 적을 겨눈다(적이 없으면 마우스). 그 밖에는 마우스.
func _keyboard_auto_point(from: Vector2, mouse: Vector2) -> Vector2:
	if Keybinds.code_of(SaveManager.get_setting("keybinds"), &"move_up") == 0:
		return mouse
	if Time.get_ticks_msec() - _mouse_moved_msec < int(mouse_hold_time * 1000.0):
		return mouse
	var target: Variant = nearest_point(from, _enemy_points(), auto_range)
	return target if target != null else mouse


## 스틱 방향(angle) 안쪽에서 가장 가까운 적까지의 거리. 없으면 aim_distance.
func distance_toward(from: Vector2, angle: float, points: Array[Vector2]) -> float:
	var best: float = INF
	for p in points:
		var d: float = from.distance_to(p)
		if d < best and d <= auto_range and absf(angle_difference(angle, (p - from).angle())) <= deg_to_rad(stick_cone_deg):
			best = d
	return best if best < INF else aim_distance


func _enemy_points() -> Array[Vector2]:
	_points.clear()
	if not is_inside_tree():
		return _points
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead():
			_points.append(enemy.global_position)
	return _points


## 패드 회피 방향: 왼쪽 스틱을 기울였으면 그 방향, 아니면 가까운 적의 반대쪽. 마우스 조작 중이거나 정할 수 없으면 ZERO(무기별 기본 방향을 쓴다).
func dodge_direction(from: Vector2) -> Vector2:
	if not active:
		return Vector2.ZERO
	var stick: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stick != Vector2.ZERO:
		return stick.normalized()
	var target: Variant = nearest_point(from, _enemy_points(), auto_range)
	return (from - target).normalized() if target != null else Vector2.ZERO


## from에서 max_range 안의 가장 가까운 점(없으면 null). 순수 함수.
static func nearest_point(from: Vector2, points: Array[Vector2], max_range: float) -> Variant:
	var best: Array[int] = ChainPick.nearest(from, points, 1, max_range)
	return points[best[0]] if not best.is_empty() else null
