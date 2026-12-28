extends Node2D
# 흔들림: 처음 각도·위치를 기준으로 사인파로 흔들거나 떠다닌다(스카프 꼬리, 망토, 떠 있는 조각). 시작 위상은 무작위.

@export var angle_deg: float = 12.0
@export var bob: Vector2 = Vector2.ZERO
@export var speed: float = 6.0
## 움직이는 반대쪽으로 끌리는 각도(도, 0 = 안 끌림). drag_speed(px/s)로 움직일 때 이만큼이고, 더 빠르면 drag_max배까지.
@export var drag_deg: float = 0.0
@export var drag_speed: float = 120.0
@export var drag_max: float = 1.8
## 위로 갈 때 길어지고 아래로 갈 때 짧아지는 비율, 끌림이 따라오는 빠르기.
@export var drag_stretch: float = 0.12
@export var drag_follow: float = 9.0

## 한 프레임에 이보다(px) 멀리 옮겨지면 움직임이 아니라 자리 옮김(방 이동)으로 보고 무시한다.
const JUMP: float = 60.0

var _base_rotation: float
var _base_position: Vector2
var _t: float = 0.0
var _last: Vector2
var _move: Vector2 = Vector2.ZERO


func _ready() -> void:
	_base_rotation = rotation
	_base_position = position
	_last = global_position
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta * speed
	var s: float = sin(_t)
	rotation = _base_rotation + deg_to_rad(angle_deg) * s
	position = _base_position + bob * s
	if drag_deg > 0.0 and delta > 0.0:
		_drag(delta, s)


func _drag(delta: float, s: float) -> void:
	var step: Vector2 = global_position - _last
	_last = global_position
	if step.length() > JUMP:
		step = Vector2.ZERO
	_move = _move.lerp(step / delta, 1.0 - exp(-drag_follow * delta))
	var pull: Vector2 = (_move / drag_speed).limit_length(drag_max)
	# 빠를수록 더 크게 펄럭인다.
	rotation = _base_rotation + deg_to_rad(drag_deg * pull.x + angle_deg * s * (1.0 + pull.length()))
	scale.y = 1.0 - pull.y * drag_stretch
