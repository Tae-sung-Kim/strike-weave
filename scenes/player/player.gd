class_name Player
extends CharacterBody2D
# 책임: 이동 입력, 마우스 조준, 공격 1타(히트박스 + 베기 이펙트), 걷기 bob 연출(Visual만 움직임). 콤보는 아직 없다.

@export var move_speed: float = 120.0
@export var weapon: WeaponData
@export var attack_skill: SkillData

@export_group("Walk Bob")
@export var bob_height: float = 2.0
@export var bob_half_time: float = 0.12
@export var squash_amount: float = 0.08

@export_group("Slash Effect")
## 베기 부채꼴의 반각(도).
@export var slash_half_angle_deg: float = 30.0
## 휘두르는 각도(도). -값에서 +값으로 돈다.
@export var swing_angle_deg: float = 45.0
@export var slash_segments: int = 8
## 휘두르는 시간 = motion_time × 이 비율. 나머지 시간은 사라지기만 한다.
@export var swing_time_ratio: float = 0.5

var aim_angle: float = 0.0

var _is_moving: bool = false
var _visual_tween: Tween
var _slash_tween: Tween
var _motion_left: float = 0.0

@onready var visual: Node2D = $Visual
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var hitbox: Area2D = $WeaponPivot/Hitbox
@onready var hitbox_shape: CollisionShape2D = $WeaponPivot/Hitbox/CollisionShape2D
@onready var slash_effect: Polygon2D = $WeaponPivot/SlashEffect


func _ready() -> void:
	assert(weapon != null and attack_skill != null, "Player에 weapon과 attack_skill .tres를 연결해야 한다")
	# 히트박스와 베기 이펙트 크기는 스킬 데이터(area)에서 정한다.
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = attack_skill.area
	hitbox_shape.shape = circle
	hitbox_shape.position = Vector2(attack_skill.area, 0.0)
	slash_effect.polygon = _make_fan(attack_skill.area * 2.0, deg_to_rad(slash_half_angle_deg))
	slash_effect.visible = false


func _physics_process(delta: float) -> void:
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

	_motion_left = maxf(0.0, _motion_left - delta)
	if Input.is_action_just_pressed("attack") and _motion_left <= 0.0:
		_attack()


func _attack() -> void:
	_motion_left = attack_skill.motion_time
	var amount: int = DamageCalc.calculate(weapon.base_damage, attack_skill.damage_multiplier)
	for body in hitbox.get_overlapping_bodies():
		if body is Enemy:
			var dir: Vector2 = global_position.direction_to(body.global_position)
			(body as Enemy).take_damage(amount, dir * attack_skill.knockback)
	_play_slash()


func _play_slash() -> void:
	if _slash_tween != null and _slash_tween.is_valid():
		_slash_tween.kill()
	var swing: float = deg_to_rad(swing_angle_deg)
	slash_effect.visible = true
	slash_effect.rotation = -swing
	slash_effect.modulate.a = 1.0
	_slash_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_slash_tween.tween_property(slash_effect, "rotation", swing, attack_skill.motion_time * swing_time_ratio)
	_slash_tween.parallel().tween_property(slash_effect, "modulate:a", 0.0, attack_skill.motion_time)
	_slash_tween.tween_callback(slash_effect.hide)


func _make_fan(radius: float, half_angle: float) -> PackedVector2Array:
	var points: PackedVector2Array = [Vector2.ZERO]
	for i in slash_segments + 1:
		var a: float = lerpf(-half_angle, half_angle, float(i) / slash_segments)
		points.append(Vector2.from_angle(a) * radius)
	return points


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
