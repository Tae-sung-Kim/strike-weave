class_name Enemy
extends CharacterBody2D
# 책임: EnemyData대로 이동(추적·공격 상태는 자식 EnemyAttacker), 피격(넉백·체력), 사망 알림. 코드 애니메이션은 자식 EnemyAnimator.
# 사망 연출이 끝나면 released로 풀(EnemyPool)에 돌아간다. 다시 쓸 때 풀이 reset()을 부른다.

## 사망 연출이 끝났다. 풀이 받아서 트리에서 뺀다.
signal released(enemy: Enemy)
## 소환 공격: at 주변에 부하를 불러 달라. 풀(EnemyPool)을 거쳐 Arena가 만든다.
signal summon_requested(attack: EnemyAttack, at: Vector2)

@export var data: EnemyData

@export_group("Hit Feedback")
## 넉백 속도가 줄어드는 정도(px/s²).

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

## 웅덩이를 피하는 적이 이동 방향 앞 이 거리(px)를 내다본다.
const HAZARD_LOOK_AHEAD: float = 20.0
const SITUATION_WINDUP: StringName = &"windup"
const SITUATION_BLOCKED: StringName = &"blocked"

var _hp: int = 0
## 이번 판 최대 체력 = data.max_hp × power.
var _max_hp: int = 1
## 적 강함 배율(무기 강화 단계에 비례). EnemyPool이 꺼낼 때 넣는다.
var power: float = 1.0
## 지역 속성 적이면 커진다(EnemyPool이 꺼낼 때마다 넣는다).
var size_mult: float = 1.0
## 나무 그림자(빗나감 판정). EnemyPool이 넣는다. 비어 있으면 그림자 없음.
var shadows: ShadowField
## 물웅덩이(안에 있으면 느려짐). 풀이 넣는다.
var hazards: HazardField
## 속성 지형(불 화상). Arena/EnemyPool이 넣는다.
var terrain: TerrainField
var _burn_left: float = 0.0
var _poison_left: float = 0.0
var _poison_stacks: int = 0
var _shock_left: float = -1.0
const TERRAIN_SHOCK: StatusEffect = preload("res://data/effects/shock.tres")
var _style: EnemyStyle
var _dead: bool = false
## 플레이어가 이 적의 공격을 막은 시각(초). 다음 스킬 한 번이 반격 보너스를 받는다.
var _blocked_time: float = -INF
var _knockback: Vector2 = Vector2.ZERO
## 맞은 뒤 남은 경직 시간(초): 이동·공격 준비가 멈춘다.
var _hitstun_left: float = 0.0
## 보스 단계(BossPhase). 0 = 처음.
var _phase: int = 0
## 보스 단계 속도 배율. 상태 효과(빙결) 배율과 곱해 attacker.speed_scale이 된다.
var _phase_speed: float = 1.0
var _status: StatusTracker = StatusTracker.new()
var _shield: EnemyShield
## 공중 저글링: 다시 띄운 횟수, 첫 띄움 뒤 공중 시간, 착지 경직(공중 효과 값).
var _air_relaunches: int = 0
var _air_elapsed: float = 0.0
var _land_stun: float = 0.0

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var attacker: EnemyAttacker = $Attacker
@onready var status_marks: StatusMarks = $StatusMarks
@onready var animator: EnemyAnimator = $Animator


func _ready() -> void:
	add_to_group(&"enemies")
	attacker.slammed.connect(_on_slammed)
	attacker.shot.connect(_on_shot)
	attacker.summoned.connect(_on_summoned)
	attacker.blinked.connect(_on_blinked)
	_shield = EnemyShield.new()
	add_child(_shield)
	reset()



## 겉모습·충돌체 크기 배율(데이터 크기 × 지역 속성 배율).
func body_scale() -> float:
	return data.visual_scale * size_mult

## 처음 상태로 되돌린다. 풀에서 다시 꺼낼 때 부른다(data를 먼저 넣는다).
func reset() -> void:
	spawn_id += 1
	velocity = Vector2.ZERO
	_max_hp = maxi(1, roundi(data.max_hp * power))
	_hp = _max_hp
	_dead = false
	_hitstun_left = 0.0
	_burn_left = 0.0
	_poison_left = 0.0
	_poison_stacks = 0
	_knockback = Vector2.ZERO
	last_skill_tags = []
	last_skill_time = -INF
	_blocked_time = -INF
	_phase = 0
	_phase_speed = 1.0
	_status.clear()
	_air_relaunches = 0
	_air_elapsed = 0.0
	_land_stun = 0.0
	animator.reset(body_scale(), data.tint)
	animator.set_accents(data.accent_polygons, data.accent_colors)
	if _style == null:
		_style = EnemyStyle.new(animator.body as Node2D)
	_style.apply(data.element)
	_shield.setup(data)
	# 큰 적(탱커·보스)은 충돌체도 같이 키운다.
	collision.scale = Vector2.ONE * body_scale()
	attacker.reset(data.attack, data.attack_cycle)
	status_marks.show_state(null, body_scale())
	_report_boss_health()
	collision.set_deferred("disabled", false)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_update_burn(delta)
	if _dead:
		return
	_update_shock(delta)
	_update_poison(delta)
	if _dead:
		return
	_update_status(delta)
	if _dead:
		return
	var move: Vector2 = Vector2.ZERO
	_hitstun_left = maxf(0.0, _hitstun_left - delta)
	if target != null and not _status.stunned() and _hitstun_left <= 0.0:
		var to_target: Vector2 = target.global_position - global_position
		if data.avoids_hazards and hazards != null:
			to_target = hazards.steer(global_position, to_target, HAZARD_LOOK_AHEAD)
		move = attacker.update(delta, to_target, data.move_speed * attacker.speed_scale * (hazards.speed_scale_at(global_position) if hazards != null else 1.0) * (terrain.speed_scale_at(global_position, data.element) if terrain != null and not data.is_boss else 1.0))
	var push: Vector2 = terrain.push_at(global_position, data.element) if terrain != null and not data.is_boss else Vector2.ZERO
	velocity = move + _knockback + push
	_knockback = _knockback.move_toward(Vector2.ZERO, Feel.config.knockback_decay * delta)
	move_and_slide()
	if target != null:
		_shield.face(target.global_position - global_position, delta)
	if not _status.stunned():  # 공중 상태의 띄운 몸을 걷기 흔들림이 덮어쓰지 않게
		animator.walk_bob(delta, move)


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


## 순간이동: 예고한 자리로 옮기고(앞뒤로 연기) 그 자리에서 내려찍는다.
func _on_blinked(offset: Vector2, radius: float, damage: int) -> void:
	if effects != null and hit_effect != null:
		effects.play(hit_effect, global_position, Vector2.ZERO, data.tint)
	# 벽·플레이어에 막히면 그 앞에 선다(벽 안에 끼지 않게).
	move_and_collide(offset)
	if effects != null and hit_effect != null:
		effects.play(hit_effect, global_position, Vector2.ZERO, data.tint)
	_on_slammed(radius, damage)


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
	if effect.kind == StatusEffect.Kind.AIRBORNE:
		effect = _air_effect(effect)
		if effect == null:
			return
	_status.apply(effect, hit_damage)
	if _status.stunned():
		attacker.interrupt()  # 예고 연출(부풀기)이 멈춘 타이머와 어긋나지 않게 끊는다.
	_refresh_status()


## 번개 지형 위에서 주기마다 감전(경직, 보스와 같은 속성 적은 제외).
func _update_shock(delta: float) -> void:
	var zone: TerrainData = terrain.shock_terrain_at(global_position, data.element) if terrain != null and not data.is_boss else null
	if zone == null:
		_shock_left = -1.0
		return
	if _shock_left < 0.0:
		_shock_left = zone.shock_interval
	_shock_left -= delta
	if _shock_left <= 0.0:
		_shock_left = zone.shock_interval
		var shock: StatusEffect = TERRAIN_SHOCK.duplicate()
		shock.duration = zone.shock_time
		apply_status(shock, 0)

## 독 지형 위에서 주기마다 독이 쌓이며 겹 수 × 비율만큼 피해(보스와 같은 속성 적은 제외, 벗어나면 초기화).
func _update_poison(delta: float) -> void:
	var zone: TerrainData = terrain.poison_terrain_at(global_position, data.element) if terrain != null and not data.is_boss else null
	if zone == null:
		_poison_stacks = 0
		_poison_left = 0.0
		return
	if _poison_left <= 0.0:
		_poison_left = zone.poison_interval
	_poison_left -= delta
	if _poison_left <= 0.0:
		_poison_left = zone.poison_interval
		_poison_stacks = mini(_poison_stacks + 1, zone.poison_max_stacks)
		_apply_damage(maxi(1, roundi(_max_hp * zone.poison_percent * _poison_stacks)))

## 불 지형 위에서 주기마다 최대 체력 비율 화상(보스와 같은 속성 적은 제외). 번쩍임만.
func _update_burn(delta: float) -> void:
	var pct: float = terrain.burn_percent_at(global_position, data.element) if terrain != null and not data.is_boss else 0.0
	if pct <= 0.0:
		_burn_left = 0.0
		return
	if _burn_left <= 0.0:
		_burn_left = terrain.burn_interval_at(global_position)
	_burn_left -= delta
	if _burn_left <= 0.0:
		_burn_left = terrain.burn_interval_at(global_position)
		_apply_damage(maxi(1, roundi(_max_hp * pct)))


func _update_status(delta: float) -> void:
	var before: int = _status.count()
	if before == 0:
		return
	var was_air: bool = _status.has(StatusEffect.Kind.AIRBORNE)
	if was_air:
		_air_elapsed += delta
	var bleed: int = _status.update(delta)
	if was_air and not _status.has(StatusEffect.Kind.AIRBORNE):
		_land()
	if _status.count() != before:
		_refresh_status()
	if bleed > 0:
		# 출혈: 번쩍임만(넉백·흔들림·팝업 없음).
		_apply_damage(bleed)


## 공중 효과를 저글링 규칙에 맞춘 복사본으로. 보스·엘리트는 면역, 총 체공 한도를 넘으면 null(더 못 띄움).
func _air_effect(effect: StatusEffect) -> StatusEffect:
	if data.is_boss or data.is_elite:
		return null
	var again: bool = _status.has(StatusEffect.Kind.AIRBORNE)
	var d: float = AirJuggle.next_duration(effect.duration, _air_relaunches + 1 if again else 0, _air_elapsed, effect.air_decay, effect.air_min_duration, effect.air_max_total)
	if d <= 0.0:
		return null
	if again:
		_air_relaunches += 1
	_land_stun = effect.land_stun
	var copy: StatusEffect = effect.duplicate()
	copy.duration = d
	return copy


## 착지: 저글링 기록을 지우고 짧게 경직 + 찌그러짐.
func _land() -> void:
	_air_relaunches = 0
	_air_elapsed = 0.0
	_hitstun_left = maxf(_hitstun_left, _land_stun)
	animator.shake(body_scale(), Vector2.DOWN)


func _refresh_status() -> void:
	attacker.speed_scale = _phase_speed * _status.speed_scale()
	status_marks.show_state(_status, body_scale())


## 방패 대미지 배율(방패형). from = 공격 출발점. 깨는 태그면 방패가 깨진다.
func shield_scale(from: Vector2, tags: Array[StringName]) -> float:
	return _shield.damage_scale(from - global_position, tags)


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
func take_damage(amount: int, knockback: Vector2, combo_multiplier: float = 1.0, strength: int = 0) -> void:
	if _dead:
		return
	if terrain != null and not data.is_boss:
		amount = roundi(amount * terrain.damage_taken_scale_at(global_position, data.element))
	_knockback = knockback * (1.0 - data.knockback_resist)
	if effects != null and hit_effect != null:
		var combo: bool = combo_multiplier > 1.0
		effects.play(hit_effect, global_position, knockback.normalized(), combo_spark_color if combo else spark_color, Feel.config.spark_scale_for(strength), maxi(Feel.config.spark_count_for(strength), 2 if combo else 1))
	_apply_damage(amount)
	if not _dead:
		animator.shake(body_scale(), knockback if knockback != Vector2.ZERO else Vector2.UP)
		_hitstun_left = HitReaction.hitstun(Feel.config.hitstun_duration, data.knockback_resist)


## 체력만 깎는다(번쩍임, 보스 체력·단계, 사망). take_damage와 출혈이 같이 쓴다.
func _apply_damage(amount: int) -> void:
	if _dead:
		return
	_hp -= amount
	animator.flash()
	_report_boss_health()
	_update_phase()
	if _hp <= 0:
		_die()


## 체력 구간을 넘으면 빨라지고 새 공격이 돌림에 더해진다(보스). 단계 표시는 피격 번쩍임으로 충분해서 따로 두지 않는다.
func _update_phase() -> void:
	var p: int = BossPhase.phase(float(maxi(_hp, 0)) / _max_hp, data.phase_thresholds)
	if p > _phase:
		for i in range(_phase, p):
			if i < data.phase_attacks.size() and data.phase_attacks[i] != null:
				attacker.add_cycle_attack(data.phase_attacks[i])
		_phase = p
		_phase_speed = BossPhase.speed_scale(p, data.phase_speed_step)
		_refresh_status()


func _report_boss_health() -> void:
	if data.is_boss:
		Events.boss_health_changed.emit(maxi(_hp, 0), _max_hp, tr(data.display_name))


func _die() -> void:
	_dead = true
	_status.clear()
	status_marks.show_state(null, body_scale())
	collision.set_deferred("disabled", true)
	_shield.clear()
	attacker.reset(data.attack, data.attack_cycle)
	if data.death_summon != null:
		summon_requested.emit(data.death_summon, global_position)
	Events.enemy_died.emit(data, global_position)
	Sfx.play(data.death_sfx)
	if effects != null and death_effect != null:
		effects.play(death_effect, global_position, Vector2.ZERO, data.tint, body_scale())
	animator.die(released.emit.bind(self))


## 나무 그림자 안에 있으면 확률로 플레이어 공격이 빗나간다(부를 때마다 한 번 굴림).
func roll_miss() -> bool:
	return shadows != null and shadows.roll_miss(global_position)
