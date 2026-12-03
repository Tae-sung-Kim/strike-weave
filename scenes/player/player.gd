class_name Player
extends CharacterBody2D
# 책임: 이동 입력 처리와 마우스 조준 각도 계산. 공격/콤보는 아직 없다.

@export var move_speed: float = 120.0

var aim_angle: float = 0.0

@onready var aim_line: Line2D = $AimLine


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed
	move_and_slide()
	aim_angle = (get_global_mouse_position() - global_position).angle()
	aim_line.rotation = aim_angle
