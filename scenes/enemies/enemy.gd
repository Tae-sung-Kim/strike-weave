class_name Enemy
extends CharacterBody2D
# 책임: EnemyData대로 이동(추적·공격 상태는 자식 EnemyAttacker), 피격 연출(번쩍임·넉백·흔들림), 사망 알림.
# 사망 연출이 끝나면 released로 풀(EnemyPool)에 돌아간다. 다시 쓸 때 풀이 reset()을 부른다.

## 사망 연출이 끝났다. 풀이 받아서 트리에서 뺀다.
signal released(enemy: Enemy)
## 소환 공격: at 주변에 부하를 불러 달라. 풀(EnemyPool)을 거쳐 Arena가 만든다.
signal summon_requested(attack: EnemyAttack, at: Vector2)

@export var data: EnemyData

@export_group("Hit Feedback")
@export var flash_time: float = 0.1
@export var shake_strength: float = 2.0
@export var shake_time: float = 0.12
## 맞는 순간 몸 크기(가로, 세로 배율, 기준 data.visual_scale). squash_time 동안 튕기며 돌아온다.
@export var squash_scale: Vector2 = Vector2(1.3, 0.7)
@export var squash_time: float = 0.18
## 넉백 속도가 줄어드는 정도(px/s²).
@export var knockback_decay: float = 900.0
@export var death_time: float = 0.15

@export_group("Walk Bob")
## 이동 중 몸(Visual/Body)이 통통 튀는 높이(px)와 빠르기. 그림자는 바닥에 남는다.
@export var walk_bob_height: float = 1.5
@export var walk_bob_speed: float = 14.0

@export_group("Effects")
## 맞을 때 불꽃(맞은 방향), 죽을 때 폭발(적 색). Enemy 씬에서 연결한다.
@export var hit_effect: PackedScene
@export var death_effect: PackedScene
@export var spark_color: Color = Color(1.0, 0.95, 0.7)
## 콤보 보너스(×1 초과)로 맞으면 이 색으로 두 배 터진다.
@export var combo_spark_color: Color = Color(0.5, 1.0, 0.5)

## 쏘는 적이 투사체를 꺼낼 풀. 생성하는 쪽(Arena의 EnemyPool)이 넣어 준다.
var projectiles: ProjectilePool
## 타격·사망 이펙트 풀. EnemyPool이 넣어 준다. 없으면 이펙트 없이 동작한다.
var effects: EffectPool
## 쫓아갈 대상. 생성하는 쪽(Arena)이 넣어 준다.
var target: Node2D
## 순서 콤보용 기억: 마지막에 맞은 스킬의 태그와 시각(초).
var last_skill_tags: Array[StringName] = []
var last_skill_time: float = -INF
## 풀에서 꺼낼 때마다 오른다. 옛 투사체가 재사용된 적을 "쏜 적"으로 착각하지 않게 비교한다.
var spawn_id: int = 0

const SITUATION_WINDUP: StringName = &"예고중"
const SITUATION_BLOCKED: StringName = &"막힘"

var _hp: int = 0
var _dead: bool = false
## 플레이어가 이 적의 공격을 막은 시각(초). 다음 스킬 한 번이 반격 보너스를 받는다.
var _blocked_time: float = -INF
var _knockback: Vector2 = Vector2.ZERO
## 보스 단계(BossPhase). 0 = 처음.
var _phase: int = 0
## 보스 단계 속도 배율. 상태 효과(빙결) 배율과 곱해 attacker.speed_scale이 된다.
var _phase_speed: float = 1.0
var _status: StatusTracker = StatusTracker.new()
var _visual_tween: Tween
var _bob_t: float = 0.0
var _flash_tween: Tween

@onready var visual: Node2D = $Visual
@onready var body: Node2D = $Visual/Body
@onready var body_material: ShaderMaterial = $Visual/Body.material
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var attacker: EnemyAttacker = $Attacker
@onready var status_marks: StatusMarks = $StatusMarks


func _ready() -> void:
	attacker.slammed.connect(_on_slammed)
	attacker.shot.connect(_on_shot)
	attacker.summoned.connect(_on_summoned)
	reset()


## 처음 상태로 되돌린다. 풀에서 다시 꺼낼 때 부른다(data를 먼저 넣는다).
func reset() -> void:
	spawn_id += 1
	velocity = Vector2.ZERO
	_kill(_visual_tween)
	_kill(_flash_tween)
	_hp = data.max_hp
	_dead = false
	_knockback = Vector2.ZERO
	last_skill_tags = []
	last_skill_time = -INF
	_blocked_time = -INF
	_phase = 0
	_phase_speed = 1.0
	_status.clear()
	visual.position = Vector2.ZERO
	body.position = Vector2.ZERO
	_bob_t = 0.0
	visual.rotation = 0.0
	visual.scale = Vector2.ONE * data.visual_scale
	visual.modulate = data.tint
	# 큰 적(탱커·보스)은 충돌체도 같이 키운다.
	collision.scale = Vector2.ONE * data.visual_scale
	attacker.reset(data.attack, data.attack_cycle)
	status_marks.show_state(null, data.visual_scale)
	body_material.set_shader_parameter("flash_amount", 0.0)
	_report_boss_health()
	collision.set_deferred("disabled", false)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_update_status(delta)
	if _dead:
		return
	var move: Vector2 = Vector2.ZERO
	if target != null and not _status.stunned():
		move = attacker.update(delta, target.global_position - global_position, data.move_speed * attacker.speed_scale)
	velocity = move + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_decay * delta)
	move_and_slide()
	if not _status.stunned():  # 공중 상태의 띄운 몸을 걷기 흔들림이 덮어쓰지 않게
		_walk_bob(delta, move)


## 플레이어 접촉 판정용: 걸을 때는 data.contact_damage(기본 0), 돌진 중에는 공격 대미지(감전으로 멈춘 돌진은 제외).
func current_contact_damage() -> int:
	return data.contact_damage if _status.stunned() else maxi(data.contact_damage, attacker.contact_damage())


func _on_slammed(radius: float, damage: int) -> void:
	var player: Player = target as Player
	if player != null and global_position.distance_to(player.global_position) <= radius:
		player.take_hit(damage, global_position, self)


func _on_shot(dir: Vector2, attack: EnemyAttack) -> void:
	if projectiles == null or attack.projectile_scene == null:
		return
	projectiles.acquire(attack.projectile_scene).launch(global_position, dir, attack.projectile_speed, attack.damage, attack.projectile_lifetime, self)


func _on_summoned(attack: EnemyAttack) -> void:
	summon_requested.emit(attack, global_position)


func is_dead() -> bool:
	return _dead


## 지금 상황 태그(콤보 규칙의 앞 태그로 쓰인다). 예고 중 = 예고중, 막힌 지 chain_time 이내 = 막힘.
func situation_tags(now: float, chain_time: float) -> Array[StringName]:
	var tags: Array[StringName] = []
	if attacker.is_winding_up():
		tags.append(SITUATION_WINDUP)
	if now - _blocked_time <= chain_time:
		tags.append(SITUATION_BLOCKED)
	_status.append_tags(tags)
	return tags


## 속성 반응이 상태(태그)를 지운다.
func remove_status(tag: StringName) -> void:
	if _status.remove_tag(tag):
		_refresh_status()


## 상태 효과를 건다(스킬이 맞힌 뒤). hit_damage = 그 타격 대미지.
func apply_status(effect: StatusEffect, hit_damage: int) -> void:
	if _dead:
		return
	_status.apply(effect, hit_damage)
	if _status.stunned():
		attacker.interrupt()  # 예고 연출(부풀기)이 멈춘 타이머와 어긋나지 않게 끊는다.
	_refresh_status()


func _update_status(delta: float) -> void:
	var before: int = _status.count()
	if before == 0:
		return
	var bleed: int = _status.update(delta)
	if _status.count() != before:
		_refresh_status()
	if bleed > 0:
		# 출혈: 번쩍임만(넉백·흔들림·팝업 없음).
		_apply_damage(bleed)


func _refresh_status() -> void:
	attacker.speed_scale = _phase_speed * _status.speed_scale()
	status_marks.show_state(_status, data.visual_scale)


## 플레이어가 이 적의 공격을 막았다.
func mark_blocked() -> void:
	_blocked_time = RunManager.game_time()


## 예고 중이면 공격을 끊는다(끊는 스킬에 맞았을 때).
func interrupt_attack() -> void:
	attacker.interrupt()


## 스킬에 맞았다. 막힘 반격은 한 번만.
func remember_skill(tags: Array[StringName], time: float) -> void:
	last_skill_tags = tags
	last_skill_time = time
	_blocked_time = -INF


## combo_multiplier > 1이면 불꽃이 콤보 색으로 두 배(배율 글자는 ComboPopups).
func take_damage(amount: int, knockback: Vector2, combo_multiplier: float = 1.0) -> void:
	if _dead:
		return
	_knockback = knockback * (1.0 - data.knockback_resist)
	if effects != null and hit_effect != null:
		var combo: bool = combo_multiplier > 1.0
		effects.play(hit_effect, global_position, knockback.normalized(), combo_spark_color if combo else spark_color, 1.0, 2 if combo else 1)
	_apply_damage(amount)
	if not _dead:
		_play_shake()


## 체력만 깎는다(번쩍임, 보스 체력·단계, 사망). take_damage와 출혈이 같이 쓴다.
func _apply_damage(amount: int) -> void:
	if _dead:
		return
	_hp -= amount
	_play_flash()
	_report_boss_health()
	_update_phase()
	if _hp <= 0:
		_die()


func _play_flash() -> void:
	_kill(_flash_tween)
	_set_flash(1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, flash_time)


func _set_flash(value: float) -> void:
	body_material.set_shader_parameter("flash_amount", value)


## 떨림(position)과 찌그러짐(scale)을 한 Tween에서 동시에.
func _play_shake() -> void:
	_kill(_visual_tween)
	visual.scale = squash_scale * data.visual_scale
	_visual_tween = create_tween().set_parallel(true)
	var step: float = shake_time / 3.0
	_visual_tween.tween_property(visual, "position", Vector2(shake_strength, 0.0), step)
	_visual_tween.tween_property(visual, "position", Vector2(-shake_strength, 0.0), step).from(Vector2(shake_strength, 0.0)).set_delay(step)
	_visual_tween.tween_property(visual, "position", Vector2.ZERO, step).from(Vector2(-shake_strength, 0.0)).set_delay(step * 2.0)
	_visual_tween.tween_property(visual, "scale", Vector2.ONE * data.visual_scale, squash_time).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## 체력 구간을 넘으면 빨라진다(보스). 단계 표시는 피격 번쩍임으로 충분해서 따로 두지 않는다.
func _update_phase() -> void:
	var p: int = BossPhase.phase(float(maxi(_hp, 0)) / data.max_hp, data.phase_thresholds)
	if p > _phase:
		_phase = p
		_phase_speed = BossPhase.speed_scale(p, data.phase_speed_step)
		_refresh_status()


func _report_boss_health() -> void:
	if data.is_boss:
		Events.boss_health_changed.emit(maxi(_hp, 0), data.max_hp, data.display_name)


func _die() -> void:
	_dead = true
	_status.clear()
	status_marks.show_state(null, data.visual_scale)
	collision.set_deferred("disabled", true)
	attacker.reset(data.attack, data.attack_cycle)
	Events.enemy_died.emit(data, global_position)
	Sfx.play(data.death_sfx)
	if effects != null and death_effect != null:
		effects.play(death_effect, global_position, Vector2.ZERO, data.tint, data.visual_scale)
	_kill(_visual_tween)
	_visual_tween = create_tween()
	_visual_tween.tween_property(visual, "scale", Vector2.ZERO, death_time)
	_visual_tween.tween_callback(released.emit.bind(self))


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _walk_bob(delta: float, move: Vector2) -> void:
	if move == Vector2.ZERO:
		_bob_t = 0.0
		body.position.y = move_toward(body.position.y, 0.0, walk_bob_height * delta * 10.0)
		return
	_bob_t += delta * walk_bob_speed
	body.position.y = -absf(sin(_bob_t)) * walk_bob_height
