extends Node2D
# 흔들림: 처음 각도·위치를 기준으로 사인파로 흔들거나 떠다닌다(스카프 꼬리, 망토, 떠 있는 조각). 시작 위상은 무작위.

@export var angle_deg: float = 12.0
@export var bob: Vector2 = Vector2.ZERO
@export var speed: float = 6.0

var _base_rotation: float
var _base_position: Vector2
var _t: float = 0.0


func _ready() -> void:
	_base_rotation = rotation
	_base_position = position
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta * speed
	var s: float = sin(_t)
	rotation = _base_rotation + deg_to_rad(angle_deg) * s
	position = _base_position + bob * s
