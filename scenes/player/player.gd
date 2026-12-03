class_name Player
extends CharacterBody2D
# 책임: 이동 입력 처리, 마우스 조준 각도 계산, 걷기 bob 연출(Visual만 움직임). 공격/콤보는 아직 없다.

@export var move_speed: float = 120.0

@export_group("Walk Bob")
@export var bob_height: float = 2.0
@export var bob_half_time: float = 0.12
@export var squash_amount: float = 0.08

var aim_angle: float = 0.0

var _is_moving: bool = false
var _visual_tween: Tween

@onready var visual: Node2D = $Visual
@onready var weapon_pivot: Node2D = $WeaponPivot


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed
	move_and_slide()
	aim_angle = (get_global_mouse_position() - global_position).angle()
	weapon_pivot.rotation = aim_angle

	var moving: bool = direction != Vector2.ZERO
	if moving != _is_moving:
		_is_moving = moving
		if moving:
			_start_walk_bob()
		else:
			_stop_walk_bob()


func _start_walk_bob() -> void:
	_kill_visual_tween()
	_visual_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 올라갈 때 늘어나고(stretch), 내려올 때 눌린다(squash).
	_visual_tween.tween_property(visual, "position:y", -bob_height, bob_half_time)
	_visual_tween.parallel().tween_property(visual, "scale", Vector2(1.0 - squash_amount, 1.0 + squash_amount), bob_half_time)
	_visual_tween.tween_property(visual, "position:y", 0.0, bob_half_time)
	_visual_tween.parallel().tween_property(visual, "scale", Vector2(1.0 + squash_amount, 1.0 - squash_amount), bob_half_time)


func _stop_walk_bob() -> void:
	_kill_visual_tween()
	_visual_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_visual_tween.tween_property(visual, "position:y", 0.0, bob_half_time)
	_visual_tween.parallel().tween_property(visual, "scale", Vector2.ONE, bob_half_time)


func _kill_visual_tween() -> void:
	if _visual_tween != null and _visual_tween.is_valid():
		_visual_tween.kill()
