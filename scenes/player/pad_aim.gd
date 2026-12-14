class_name PadAim
extends Node
# 책임: 게임패드 조준. 마지막에 쓴 장치(패드/마우스)를 기억하고, 패드면 오른쪽 스틱 각도(놓으면 마지막 각도 유지)로 조준점을 만든다.

## 패드 조준점을 플레이어에서 이 거리(px)에 둔다(비·폭발 같은 지점 스킬용).
@export var aim_distance: float = 90.0
## 패드로 보는 최소 스틱 기울기(떨림으로 장치가 바뀌지 않게).
@export_range(0.1, 1.0) var activate_threshold: float = 0.5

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
