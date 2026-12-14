class_name PadAim
extends Node
# 책임: 게임패드 조준. 마지막에 쓴 장치(패드/마우스)를 기억하고, 패드면 오른쪽 스틱 각도(놓으면 마지막 각도 유지)로 조준점을 만든다. 스틱을 건드리지 않으면 가까운 적을 자동 조준한다.

## 패드 조준점을 플레이어에서 이 거리(px)에 둔다(비·폭발 같은 지점 스킬용).
@export var aim_distance: float = 90.0
## 패드로 보는 최소 스틱 기울기(떨림으로 장치가 바뀌지 않게).
@export_range(0.1, 1.0) var activate_threshold: float = 0.5
## 패드로 조준할 때 이 거리(px) 안의 가장 가까운 적을 자동으로 겨눈다(오른쪽 스틱을 기울이면 그 방향이 우선).
@export var auto_range: float = 360.0

var active: bool = false
var _angle: float = 0.0
var _was_active: bool = false


func _input(event: InputEvent) -> void:
	var next: bool = active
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
		return mouse
	if not _was_active:
		_was_active = true
		_angle = last_angle
	var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick != Vector2.ZERO:
		_angle = stick.angle()
		return from + Vector2.from_angle(_angle) * aim_distance
	# 스틱을 안 건드리면 가까운 적을 자동으로 겨눈다(근접·원거리·지점 스킬 모두 이 점을 쓴다). 적이 없으면 마지막 각도.
	var target: Variant = nearest_point(from, _enemy_points(), auto_range)
	if target != null:
		_angle = (target - from).angle()
		return target
	return from + Vector2.from_angle(_angle) * aim_distance


func _enemy_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	if not is_inside_tree():
		return points
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead():
			points.append(enemy.global_position)
	return points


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
