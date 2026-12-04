class_name Enemy
extends CharacterBody2D
# 책임: EnemyData대로 이동(추적·공격 상태는 자식 EnemyAttacker), 피격 연출(번쩍임·넉백·흔들림), 사망 알림.
# 사망 연출이 끝나면 released로 풀(EnemyPool)에 돌아간다. 다시 쓸 때 풀이 reset()을 부른다.

## 사망 연출이 끝났다. 풀이 받아서 트리에서 뺀다.
signal released(enemy: Enemy)

@export var data: EnemyData

@export_group("Hit Feedback")
@export var flash_time: float = 0.1
@export var shake_strength: float = 2.0
@export var shake_time: float = 0.12
## 넉백 속도가 줄어드는 정도(px/s²).
@export var knockback_decay: float = 900.0
@export var death_time: float = 0.15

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
## 쫓아갈 대상. 생성하는 쪽(Arena)이 넣어 준다.
var target: Node2D
## 순서 콤보용 기억: 마지막에 맞은 스킬의 태그와 시각(초).
var last_skill_tags: Array[StringName] = []
var last_skill_time: float = -INF

var _hp: int = 0
var _dead: bool = false
var _knockback: Vector2 = Vector2.ZERO
var _visual_tween: Tween
var _flash_tween: Tween

@onready var visual: Node2D = $Visual
@onready var body_material: ShaderMaterial = $Visual/Body.material
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var attacker: EnemyAttacker = $Attacker


func _ready() -> void:
	attacker.slammed.connect(_on_slammed)
	attacker.shot.connect(_on_shot)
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
	visual.position = Vector2.ZERO
	visual.rotation = 0.0
	visual.scale = Vector2.ONE * data.visual_scale
	visual.modulate = data.tint
	# 큰 적(탱커·보스)은 충돌체도 같이 키운다.
	collision.scale = Vector2.ONE * data.visual_scale
	attacker.reset(data.attack)
	body_material.set_shader_parameter("flash_amount", 0.0)
	collision.set_deferred("disabled", false)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var move: Vector2 = Vector2.ZERO
	if target != null:
		move = attacker.update(delta, target.global_position - global_position, data.move_speed)
	velocity = move + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_decay * delta)
	move_and_slide()


## 플레이어 접촉 판정용: 걸을 때는 data.contact_damage(기본 0), 돌진 중에는 공격 대미지.
func current_contact_damage() -> int:
	return maxi(data.contact_damage, attacker.contact_damage())


func _on_slammed(radius: float, damage: int) -> void:
	var player: Player = target as Player
	if player != null and global_position.distance_to(player.global_position) <= radius:
		player.take_hit(damage, global_position)


func _on_shot(dir: Vector2, attack: EnemyAttack) -> void:
	if projectiles == null or attack.projectile_scene == null:
		return
	projectiles.acquire(attack.projectile_scene).launch(global_position, dir, attack.projectile_speed, attack.damage, attack.projectile_lifetime)


func remember_skill(tags: Array[StringName], time: float) -> void:
	last_skill_tags = tags
	last_skill_time = time


## combo_multiplier가 1.0이 아니면 적 위에 배율(또는 단어)을 띄운다.
func take_damage(amount: int, knockback: Vector2, combo_multiplier: float = 1.0) -> void:
	if _dead:
		return
	if not is_equal_approx(combo_multiplier, 1.0):
		_show_combo_popup(combo_multiplier)
	_hp -= amount
	_knockback = knockback * (1.0 - data.knockback_resist)
	_play_flash()
	if _hp <= 0:
		_die()
	else:
		_play_shake()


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


func _die() -> void:
	_dead = true
	collision.set_deferred("disabled", true)
	attacker.reset(data.attack)
	Events.enemy_died.emit(data.id, data.xp)
	_kill(_visual_tween)
	_visual_tween = create_tween()
	_visual_tween.tween_property(visual, "scale", Vector2.ZERO, death_time)
	_visual_tween.tween_callback(released.emit.bind(self))


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
