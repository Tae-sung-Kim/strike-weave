class_name Torch
extends Node2D
# 책임: 횃불 하나의 빛무리 깜빡임(크기·밝기). 불꽃은 자식 CPUParticles2D가 스스로 계속 낸다.

## 깜빡임 빠르기와 세기(크기·밝기 흔들림 비율).
@export var flicker_speed: float = 11.0
@export var flicker_amount: float = 0.12

var _t: float = 0.0
var _glow_scale: Vector2
var _glow_alpha: float

@onready var glow: Sprite2D = $Glow


func _ready() -> void:
	_t = randf() * 10.0
	_glow_scale = glow.scale
	_glow_alpha = glow.modulate.a


func _process(delta: float) -> void:
	_t += delta * flicker_speed
	var k: float = sin(_t) * 0.6 + sin(_t * 2.3 + 1.0) * 0.4
	glow.scale = _glow_scale * (1.0 + k * flicker_amount)
	glow.modulate.a = _glow_alpha * (1.0 + k * flicker_amount)
