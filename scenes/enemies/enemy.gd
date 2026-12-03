class_name Enemy
extends CharacterBody2D
# 책임: EnemyData대로 타깃 추적, 피격 연출(번쩍임·넉백·흔들림), 사망 알림.
# shortcut: 풀 없이 queue_free한다(CLAUDE.md 성능 예외: 적 1종 시험). 웨이브 스포너 때 reset()을 풀 반환 경로로 쓴다.

@export var data: EnemyData

@export_group("Hit Feedback")
@export var flash_time: float = 0.1
@export var shake_strength: float = 2.0
@export var shake_time: float = 0.12
## 넉백 속도가 줄어드는 정도(px/s²).
@export var knockback_decay: float = 900.0
@export var death_time: float = 0.15

## 쫓아갈 대상. 생성하는 쪽(Arena)이 넣어 준다.
var target: Node2D

var _hp: int = 0
var _dead: bool = false
var _knockback: Vector2 = Vector2.ZERO
var _visual_tween: Tween
var _flash_tween: Tween

@onready var visual: Node2D = $Visual
@onready var body_material: ShaderMaterial = $Visual/Body.material
@onready var collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	reset()


## 처음 상태로 되돌린다. 풀이 생기면 풀 반환 시 이 함수를 쓴다.
func reset() -> void:
	_kill(_visual_tween)
	_kill(_flash_tween)
	_hp = data.max_hp
	_dead = false
	_knockback = Vector2.ZERO
	visual.position = Vector2.ZERO
	visual.rotation = 0.0
	visual.scale = Vector2.ONE * data.visual_scale
	visual.modulate = data.tint
	body_material.set_shader_parameter("flash_amount", 0.0)
	collision.set_deferred("disabled", false)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var chase: Vector2 = Vector2.ZERO
	if target != null:
		chase = global_position.direction_to(target.global_position) * data.move_speed
	velocity = chase + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_decay * delta)
	move_and_slide()


func take_damage(amount: int, knockback: Vector2) -> void:
	if _dead:
		return
	_hp -= amount
	_knockback = knockback
	_play_flash()
	if _hp <= 0:
		_die()
	else:
		_play_shake()


func _play_flash() -> void:
	_kill(_flash_tween)
	_set_flash(1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, flash_time)


func _set_flash(value: float) -> void:
	body_material.set_shader_parameter("flash_amount", value)


func _play_shake() -> void:
	_kill(_visual_tween)
	_visual_tween = create_tween()
	var step: float = shake_time / 3.0
	_visual_tween.tween_property(visual, "position", Vector2(shake_strength, 0.0), step)
	_visual_tween.tween_property(visual, "position", Vector2(-shake_strength, 0.0), step)
	_visual_tween.tween_property(visual, "position", Vector2.ZERO, step)


func _die() -> void:
	_dead = true
	collision.set_deferred("disabled", true)
	Events.enemy_died.emit(data.id)
	_kill(_visual_tween)
	_visual_tween = create_tween()
	_visual_tween.tween_property(visual, "scale", Vector2.ZERO, death_time)
	_visual_tween.tween_callback(queue_free)


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
