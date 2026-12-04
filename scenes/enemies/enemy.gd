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
## 넉백 속도가 줄어드는 정도(px/s²).
@export var knockback_decay: float = 900.0
@export var death_time: float = 0.15

@export_group("Effects")
## 맞을 때 불꽃(맞은 방향), 죽을 때 폭발(적 색). Enemy 씬에서 연결한다.
@export var hit_effect: PackedScene
@export var death_effect: PackedScene
@export var spark_color: Color = Color(1.0, 0.95, 0.7)
## 콤보 보너스(×1 초과)로 맞으면 이 색으로 두 배 터진다.
@export var combo_spark_color: Color = Color(0.5, 1.0, 0.5)

@export_group("Combo Popup")
## true = 배율 숫자(회색 박스, 밸런스 확인용), false = 단어(출시용).
@export var show_multiplier_numbers: bool = true
@export var bonus_color: Color = Color(0.4, 1.0, 0.4)
@export var penalty_color: Color = Color(1.0, 0.4, 0.4)
@export var bonus_word: String = "효과적!"
@export var penalty_word: String = "약함…"
@export var popup_offset: Vector2 = Vector2(-12.0, -24.0)
@export var popup_rise: float = 14.0
@export var popup_time: float = 0.6

## 쏘는 적이 투사체를 꺼낼 풀. 생성하는 쪽(Arena의 EnemyPool)이 넣어 준다.
var projectiles: ProjectilePool
## 타격·사망 이펙트 풀. EnemyPool이 넣어 준다. 없으면 이펙트 없이 동작한다.
var effects: EffectPool
## 쫓아갈 대상. 생성하는 쪽(Arena)이 넣어 준다.
var target: Node2D
## 순서 콤보용 기억: 마지막에 맞은 스킬의 태그와 시각(초).
var last_skill_tags: Array[StringName] = []
var last_skill_time: float = -INF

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
var _flash_tween: Tween

@onready var visual: Node2D = $Visual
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
	visual.rotation = 0.0
	visual.scale = Vector2.ONE * data.visual_scale
	visual.modulate = data.tint
	# 큰 적(탱커·보스)은 충돌체도 같이 키운다.
	collision.scale = Vector2.ONE * data.visual_scale
	attacker.reset(data.attack, data.attack_cycle)
	status_marks.show_state(false, false, data.visual_scale)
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
	if target != null:
		move = attacker.update(delta, target.global_position - global_position, data.move_speed * attacker.speed_scale)
	velocity = move + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_decay * delta)
	move_and_slide()


## 플레이어 접촉 판정용: 걸을 때는 data.contact_damage(기본 0), 돌진 중에는 공격 대미지.
func current_contact_damage() -> int:
	return maxi(data.contact_damage, attacker.contact_damage())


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


## 지금 상황 태그(콤보 규칙의 앞 태그로 쓰인다). 예고 중 = 예고중, 막힌 지 chain_time 이내 = 막힘.
func situation_tags(now: float, chain_time: float) -> Array[StringName]:
	var tags: Array[StringName] = []
	if attacker.is_winding_up():
		tags.append(SITUATION_WINDUP)
	if now - _blocked_time <= chain_time:
		tags.append(SITUATION_BLOCKED)
	_status.append_tags(tags)
	return tags


## 상태 효과를 건다(스킬이 맞힌 뒤). hit_damage = 그 타격 대미지.
func apply_status(effect: StatusEffect, hit_damage: int) -> void:
	if _dead:
		return
	_status.apply(effect, hit_damage)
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
	status_marks.show_state(_status.has(StatusEffect.Kind.BLEED), _status.has(StatusEffect.Kind.CHILL), data.visual_scale)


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


## combo_multiplier가 1.0이 아니면 적 위에 배율(또는 단어)을 띄운다.
func take_damage(amount: int, knockback: Vector2, combo_multiplier: float = 1.0) -> void:
	if _dead:
		return
	if not is_equal_approx(combo_multiplier, 1.0):
		_show_combo_popup(combo_multiplier)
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


# shortcut: 팝업마다 Label을 새로 만든다. 웨이브에서 타격이 많아지면 scenes/effects/ 팝업 씬 + 풀로 옮긴다.
func _show_combo_popup(multiplier: float) -> void:
	var bonus: bool = multiplier > 1.0
	var label: Label = Label.new()
	if show_multiplier_numbers:
		label.text = "×%.1f" % multiplier
	else:
		label.text = bonus_word if bonus else penalty_word
	label.modulate = bonus_color if bonus else penalty_color
	label.position = popup_offset
	# 적이 죽어 사라져도 글자가 남도록 현재 씬(아레나)에 붙인다. 씬이 없으면(테스트) 자기 자신에.
	var host: Node = get_tree().current_scene
	if host == null:
		host = self
	else:
		label.position += global_position
	host.add_child(label)
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - popup_rise, popup_time)
	tween.parallel().tween_property(label, "modulate:a", 0.0, popup_time)
	tween.tween_callback(label.queue_free)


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
	status_marks.show_state(false, false, data.visual_scale)
	collision.set_deferred("disabled", true)
	attacker.reset(data.attack, data.attack_cycle)
	Events.enemy_died.emit(data.id, data.xp)
	if effects != null and death_effect != null:
		effects.play(death_effect, global_position, Vector2.ZERO, data.tint, data.visual_scale)
	_kill(_visual_tween)
	_visual_tween = create_tween()
	_visual_tween.tween_property(visual, "scale", Vector2.ZERO, death_time)
	_visual_tween.tween_callback(released.emit.bind(self))


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
