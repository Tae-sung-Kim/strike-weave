class_name Player
extends CharacterBody2D
# 책임: 이동 입력, 마우스 조준, 평타·스킬 사용(쿨타임, 모션 잠금, 대미지는 DamageCalc), 걷기 bob 연출(Visual만 움직임).

# shortcut: 한 번에 32마리까지만 맞는다. 웨이브에서 적이 빽빽해지면 늘리거나 @export로 올린다.
const MAX_HITS: int = 32
## 스킬 칸 입력 액션. 0번 = Q, 1번 = E, 2번 = R.
const SKILL_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3"]

@export var move_speed: float = 120.0
@export var weapon: WeaponData
## 스킬 칸. 0번 = Q, 1번 = E, 2번 = R.
@export var skills: Array[SkillData] = []
## 순서 콤보 규칙 표.
@export var combo_table: ComboTable
## 공격이 맞는 레이어(기본: enemy).
@export_flags_2d_physics var hit_mask: int = 2

@export_group("Walk Bob")
@export var bob_height: float = 2.0
@export var bob_half_time: float = 0.12
@export var squash_amount: float = 0.08

@export_group("Health")
@export var max_hp: int = 100
## 맞은 뒤 무적 시간(초). 적과 닿아 있는 동안 매 프레임 깎이지 않게 한다.
@export var hurt_invuln_time: float = 0.6
## 회피 시작부터 무적 시간(초).
@export var dodge_invuln_time: float = 0.2
@export var hurt_knockback: float = 160.0
@export var hurt_knockback_decay: float = 900.0
@export var hurt_flash_time: float = 0.1
## 무적 중 깜빡임 주기(초).
@export var blink_interval: float = 0.08

@export_group("Dodge")
@export var dodge_speed: float = 360.0
@export var dodge_time: float = 0.18
@export var dodge_cooldown: float = 1.2
## 회피 중 Visual 모양(납작하게)과 투명도.
@export var dodge_squash: Vector2 = Vector2(1.3, 0.7)
@export var dodge_alpha: float = 0.5
## 회피 시작 시 납작해지는 데 걸리는 시간 = dodge_time × 이 비율.
@export var dodge_squash_ratio: float = 0.3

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
var _cooldowns: Array[float] = []
var _dodge_left: float = 0.0
var _dodge_cooldown_left: float = 0.0
var _dodge_dir: Vector2 = Vector2.RIGHT
var _hp: int = 0
var _invuln_left: float = 0.0
var _dead: bool = false
var _knockback: Vector2 = Vector2.ZERO
var _flash_tween: Tween
var _hit_shape: CircleShape2D = CircleShape2D.new()
var _hit_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()

@onready var visual: Node2D = $Visual
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var slash_effect: Polygon2D = $WeaponPivot/SlashEffect
@onready var hurtbox: Area2D = $Hurtbox
@onready var body_material: ShaderMaterial = $Visual/Body.material


func _ready() -> void:
	assert(weapon != null and weapon.basic_attack != null and combo_table != null, "Player에 weapon(basic_attack 포함)과 combo_table .tres를 연결해야 한다")
	_cooldowns.resize(skills.size())
	_cooldowns.fill(0.0)
	_hit_query.shape = _hit_shape
	_hit_query.collision_mask = hit_mask
	slash_effect.visible = false
	_hp = max_hp
	# 다음 프레임에 알린다: 형제 노드(HUD)의 _ready가 아직 연결 전일 수 있다.
	Events.player_health_changed.emit.call_deferred(_hp, max_hp)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	aim_angle = (get_global_mouse_position() - global_position).angle()
	weapon_pivot.rotation = aim_angle
	_tick_timers(delta)

	# 회피 중에는 이동·공격·스킬 입력을 받지 않는다(벽에는 부딪힌다).
	if _dodge_left > 0.0:
		_dodge_left -= delta
		velocity = _dodge_dir * dodge_speed
		move_and_slide()
		if _dodge_left <= 0.0:
			_end_dodge()
		_check_contact_damage()
		return

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# 회피는 모션 중에도 나간다(모션 취소).
	if Input.is_action_just_pressed("dodge") and _dodge_cooldown_left <= 0.0:
		_start_dodge(direction)
		return
	# 회피 입력을 먼저 본 뒤에 접촉 대미지를 본다(닿은 순간 회피하면 무적이 먼저 걸리게).
	_check_contact_damage()
	if _dead:
		return

	velocity = direction * move_speed + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, hurt_knockback_decay * delta)
	move_and_slide()
	var moving: bool = direction != Vector2.ZERO
	if moving != _is_moving:
		_is_moving = moving
		if moving:
			_start_walk_bob()
		else:
			_stop_walk_bob()

	# 모션 중에는 평타도 스킬도 받지 않는다(이동은 된다).
	if _motion_left > 0.0:
		return
	for i in mini(skills.size(), SKILL_ACTIONS.size()):
		if Input.is_action_just_pressed(SKILL_ACTIONS[i]) and skills[i] != null and _cooldowns[i] <= 0.0:
			_cooldowns[i] = skills[i].cooldown
			_use(skills[i])
			return
	if Input.is_action_just_pressed("attack"):
		_use(weapon.basic_attack)


func _tick_timers(delta: float) -> void:
	_motion_left = maxf(0.0, _motion_left - delta)
	_dodge_cooldown_left = maxf(0.0, _dodge_cooldown_left - delta)
	_invuln_left = maxf(0.0, _invuln_left - delta)
	# 맞은 뒤 무적 중에는 깜빡인다(회피 중에는 회피 연출이 투명도를 쓴다).
	if _dodge_left <= 0.0:
		visual.visible = _invuln_left <= 0.0 or fmod(_invuln_left, blink_interval * 2.0) < blink_interval
	for i in _cooldowns.size():
		_cooldowns[i] = maxf(0.0, _cooldowns[i] - delta)


## 이동 입력 방향으로, 서 있으면 마우스 방향으로 구른다. 진행 중인 모션과 베기 이펙트는 끊는다.
func _start_dodge(input_dir: Vector2) -> void:
	_dodge_dir = input_dir.normalized() if input_dir != Vector2.ZERO else Vector2.from_angle(aim_angle)
	_dodge_left = dodge_time
	_invuln_left = maxf(_invuln_left, dodge_invuln_time)
	_dodge_cooldown_left = dodge_cooldown
	_motion_left = 0.0
	if _slash_tween != null and _slash_tween.is_valid():
		_slash_tween.kill()
	slash_effect.hide()
	_kill_visual_tween()
	_visual_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_visual_tween.tween_property(visual, "position:y", 0.0, dodge_time * dodge_squash_ratio)
	_visual_tween.parallel().tween_property(visual, "scale", dodge_squash, dodge_time * dodge_squash_ratio)
	_visual_tween.parallel().tween_property(visual, "modulate:a", dodge_alpha, dodge_time * dodge_squash_ratio)


func _end_dodge() -> void:
	_kill_visual_tween()
	# 투명도는 바로 되돌린다(걷기 bob이 곧바로 이 Tween을 끊어도 반투명으로 남지 않게).
	visual.modulate.a = 1.0
	_visual_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_visual_tween.tween_property(visual, "scale", Vector2.ONE, bob_half_time)
	# 다음 프레임에 이동 중이면 걷기 bob이 다시 시작되도록 한다.
	_is_moving = false


## 닿아 있는 적 중 가장 센 접촉 대미지 하나만 받는다. 무적 중이면 무시.
func _check_contact_damage() -> void:
	if _invuln_left > 0.0:
		return
	var damage: int = 0
	var from: Vector2 = global_position
	for body in hurtbox.get_overlapping_bodies():
		var enemy: Enemy = body as Enemy
		if enemy != null and enemy.data.contact_damage > damage:
			damage = enemy.data.contact_damage
			from = enemy.global_position
	if damage > 0:
		_take_damage(damage, from)


func _take_damage(amount: int, from: Vector2) -> void:
	_hp = maxi(0, _hp - amount)
	_invuln_left = hurt_invuln_time
	_knockback = from.direction_to(global_position) * hurt_knockback
	Events.player_health_changed.emit(_hp, max_hp)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	body_material.set_shader_parameter("flash_amount", 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void: body_material.set_shader_parameter("flash_amount", v), 1.0, 0.0, hurt_flash_time)
	if _hp <= 0:
		_die()


## 움직임을 멈추고 알린다. 판을 끝낼지는 RunManager가 정한다.
func _die() -> void:
	_dead = true
	velocity = Vector2.ZERO
	visual.visible = true
	slash_effect.hide()
	_kill_visual_tween()
	Events.player_died.emit()


## 평타와 스킬 공용: 모션 잠금, 즉시 판정(대미지는 DamageCalc), 베기 이펙트.
func _use(skill: SkillData) -> void:
	_motion_left = skill.motion_time
	# 스킬마다 범위가 달라서 Area2D 대신 즉시 질의한다(Area2D는 크기 변경이 다음 물리 프레임에 반영됨).
	_hit_shape.radius = skill.area
	_hit_query.transform = Transform2D(aim_angle, global_position + Vector2.from_angle(aim_angle) * skill.area)
	for hit in get_world_2d().direct_space_state.intersect_shape(_hit_query, MAX_HITS):
		var enemy: Enemy = hit["collider"] as Enemy
		if enemy != null:
			_hit_enemy(enemy, skill)
	_play_slash(skill)


## 적 하나에 스킬을 맞힌다. 스킬(태그 있음)은 그 적의 기억으로 순서 콤보 배율을 구하고 기억을 갱신한다. 평타는 콤보와 무관.
func _hit_enemy(enemy: Enemy, skill: SkillData) -> void:
	var multiplier: float = 1.0
	if not skill.tags.is_empty():
		# shortcut: 실제 경과 시간이라 일시정지 중에도 흐른다. 일시정지가 생기면 게임 시간 기준으로 바꾼다.
		var now: float = Time.get_ticks_msec() / 1000.0
		var sequence: float = SkillCombo.sequence_multiplier(enemy.last_skill_tags, skill.tags, now - enemy.last_skill_time, combo_table)
		var affinity: float = SkillCombo.affinity_multiplier(skill.tags, enemy.data.element, combo_table)
		multiplier = SkillCombo.final_multiplier(sequence, affinity, combo_table)
		enemy.remember_skill(skill.tags, now)
	var amount: int = DamageCalc.calculate(weapon.base_damage, skill.damage_multiplier, multiplier)
	enemy.take_damage(amount, global_position.direction_to(enemy.global_position) * skill.knockback, multiplier)


func _play_slash(skill: SkillData) -> void:
	if _slash_tween != null and _slash_tween.is_valid():
		_slash_tween.kill()
	var swing: float = deg_to_rad(swing_angle_deg)
	slash_effect.polygon = _make_fan(skill.area * 2.0, deg_to_rad(slash_half_angle_deg))
	slash_effect.color = skill.effect_color
	slash_effect.visible = true
	slash_effect.rotation = -swing
	slash_effect.modulate.a = 1.0
	_slash_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_slash_tween.tween_property(slash_effect, "rotation", swing, skill.motion_time * swing_time_ratio)
	_slash_tween.parallel().tween_property(slash_effect, "modulate:a", 0.0, skill.motion_time)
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
