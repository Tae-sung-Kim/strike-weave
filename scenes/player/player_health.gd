class_name PlayerHealth
extends Area2D
# 책임: 플레이어 체력, 적 접촉 판정, 맞은 뒤 무적·깜빡임·번쩍임, 체력/사망 알림.
# 넉백과 멈춤은 이동을 다루는 Player가 damaged/died 시그널을 받아서 한다.
# Player의 _physics_process(회피 입력)가 먼저 돌고 자식인 이 노드가 나중에 돌아서, 닿은 순간 회피하면 무적이 먼저 걸린다.

signal damaged(from: Vector2)
## take_hit 결과: 맞음 / 무적이라 무시 / 막음.
enum HitResult { HIT, IGNORED, BLOCKED }
signal died()
## 완벽 회피로 적 투사체를 지웠다.
signal projectile_dodged(at: Vector2)

@export var max_hp: int = 100
## 맞은 뒤 무적 시간(초). 적과 닿아 있는 동안 매 프레임 깎이지 않게 한다.
@export var hurt_invuln_time: float = 0.6
@export var hurt_flash_time: float = 0.1
## 맞은 뒤 무적 중 깜빡임 주기(초).
@export var blink_interval: float = 0.08
## 깜빡이고 번쩍일 겉모습. Player 씬에서 연결한다.
@export var visual: Node2D
@export var flash_body: CanvasItem

## 적 공격력 배율. 접촉·내려찍기·투사체 모든 적 공격이 take_hit을 거친다. Player가 넣는다.
var enemy_power: float = 1.0
## 보스에게 받는 대미지 감소 비율과 보스를 잡을 때 회복 비율(보스 전리품 장신구).
var boss_guard: float = 0.0
var boss_heal: float = 0.0
## 흡혈 합계(장신구, 스킬 대미지 비율). 이번 1초 동안 흡혈로 회복한 양과 그 1초의 남은 시간.
var life_steal: float = 0.0
## 지금 흡혈로 회복할 수 있는 양(시간에 따라 찬다).
var _steal_room: float = 0.0
## 속성 지형. Arena가 넣는다. 화상·독과 땅 균열(받는 대미지)에 쓴다.
var terrain: TerrainField
var _burn_left: float = 0.0
var _poison_left: float = 0.0
var _poison_stacks: int = 0
var _hp: int = 0
var _invuln_left: float = 0.0
## 완벽 회피 판정: 회피 무적 동안 맞을 뻔한 공격(돌진 접촉·적 투사체·내려찍기)이 있었나. 회피 한 번에 한 번만 센다.
var _dodge_window: float = 0.0
var _dodge_scored: bool = false
## 회피를 시작한 자리. 순간이동처럼 금방 떠나는 회피도, 그대로 있었으면 맞았을 공격을 인정한다.
var _dodge_from: Vector2 = Vector2.ZERO
var _near_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
## 적 투사체 레이어(완벽 회피 때 겹침 확인용으로만 본다).
const ENEMY_PROJECTILE_LAYER: int = 5
var _blink_left: float = 0.0
var _flash_tween: Tween
var _flash_material: ShaderMaterial
## 막기 판정(from 위치 → 막았으면 true). Player가 넣어 준다. 비어 있으면 막지 않는다.
var block_filter: Callable


## 최대 체력을 바꾸고 가득 채운다(판 시작 때 장신구 보너스를 입힐 때).
func set_max_hp(value: int) -> void:
	max_hp = maxi(1, value)
	_hp = max_hp
	Events.player_health_changed.emit.call_deferred(_hp, max_hp)


func _ready() -> void:
	set_collision_mask_value(ENEMY_PROJECTILE_LAYER, true)
	_near_query.shape = ($CollisionShape2D as CollisionShape2D).shape
	_near_query.collision_mask = collision_mask
	_near_query.collide_with_areas = true
	assert(visual != null and flash_body != null, "PlayerHealth에 visual과 flash_body를 연결해야 한다")
	_flash_material = flash_body.material as ShaderMaterial
	_hp = max_hp
	# 다음 프레임에 알린다: 다른 노드(HUD)의 _ready가 아직 연결 전일 수 있다.
	Events.player_health_changed.emit.call_deferred(_hp, max_hp)
	Events.player_heal_granted.connect(_on_heal_granted)
	Events.enemy_died.connect(_on_enemy_died_boss_heal)
	Events.skill_damage_dealt.connect(_on_skill_damage_dealt)


func _physics_process(delta: float) -> void:
	_invuln_left = maxf(0.0, _invuln_left - delta)
	if life_steal > 0.0:
		var rules: AccessoryRules = AccessoryBonus.RULES
		_steal_room = LifeSteal.refill(_steal_room, life_steal, rules.life_steal_cap, max_hp, rules.life_steal_rate, rules.life_steal_store, delta)
	if _dodge_window > 0.0:
		_dodge_window -= delta
		_check_near_miss()
	_blink_left = maxf(0.0, _blink_left - delta)
	_update_burn(delta)
	_update_poison(delta)
	visual.visible = _blink_left <= 0.0 or fmod(_blink_left, blink_interval * 2.0) < blink_interval
	if _invuln_left <= 0.0:
		_check_contact_damage()


## 회피 등으로 잠깐 무적을 준다. 진행 중인 깜빡임은 끊는다(회피 연출과 겹치지 않게, 분리 전 동작).
func grant_invuln(time: float) -> void:
	_invuln_left = maxf(_invuln_left, time)
	_blink_left = 0.0
	visual.visible = true


## 회피를 시작할 때(Player): 이 시간 동안 맞을 뻔한 공격이 있으면 완벽 회피.
func start_dodge_window(time: float) -> void:
	_dodge_window = time
	_dodge_from = global_position
	_dodge_scored = false


## 회피 중 돌진하는 적이나 적 투사체가 지금 몸이나 회피를 시작한 자리에 겹쳤나(무적이라 실제로는 안 맞는다).
## 닿은 적 투사체는 모두 사라진다(같은 방향으로 피하면 무적이 끝난 뒤 뒤따라와 맞던 것).
## 적 투사체는 monitorable이 꺼져 있어 get_overlapping_areas로는 안 보인다. 그래서 공간에 직접 묻는다.
func _check_near_miss() -> void:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for at: Vector2 in [global_position, _dodge_from]:
		_near_query.transform = Transform2D(0.0, at)
		for found: Dictionary in space.intersect_shape(_near_query):
			var bolt: Projectile = found["collider"] as Projectile
			if bolt != null and bolt.is_flying():
				_score_dodge()
				projectile_dodged.emit(bolt.global_position)
				bolt.finish()
			var enemy: Enemy = found["collider"] as Enemy
			if enemy != null and enemy.current_contact_damage() > 0:
				_score_dodge()


## 내려찍기가 몸에는 안 닿았지만 회피를 시작한 자리를 덮었으면 완벽 회피.
func check_near_slam(center: Vector2, radius: float) -> void:
	if _dodge_window > 0.0 and _hp > 0 and _dodge_from.distance_to(center) <= radius:
		_score_dodge()


func _score_dodge() -> void:
	if _dodge_scored:
		return
	_dodge_scored = true
	Events.perfect_dodge.emit(global_position)


## 닿아 있는 적 중 가장 센 접촉 대미지 하나만 받는다(걷는 적은 0, 돌진 중인 적만).
func _check_contact_damage() -> void:
	var damage: int = 0
	var from: Vector2 = global_position
	var source: Enemy = null
	for body in get_overlapping_bodies():
		var enemy: Enemy = body as Enemy
		if enemy == null:
			continue
		var hit: int = enemy.current_contact_damage()
		if hit > damage:
			damage = hit
			from = enemy.global_position
			source = enemy
	if damage > 0:
		take_hit(damage, from, source)


## 적 공격(접촉·내려찍기·투사체)이 맞혔다. 무적이면 무시, 막는 중이고 앞쪽이면 막고 원인 적에 막힘 표시.
func take_hit(amount: int, from: Vector2, source: Enemy = null) -> HitResult:
	if _invuln_left > 0.0 and _dodge_window > 0.0 and _hp > 0:
		_score_dodge()
	if _invuln_left > 0.0 or _hp <= 0:
		return HitResult.IGNORED
	if block_filter.is_valid() and block_filter.call(from):
		if source != null:
			source.mark_blocked()
		return HitResult.BLOCKED
	_take_damage(roundi(amount * enemy_power * _boss_scale(source) * (terrain.damage_taken_scale_at(global_position) if terrain != null else 1.0)), from)
	return HitResult.HIT


## 체력을 깎고 알린다(HUD·피격 신호·번쩍임). 무적·사망 처리는 부르는 쪽이 한다.
func _lose_hp(amount: int) -> void:
	_hp = maxi(0, _hp - amount)
	Events.player_health_changed.emit(_hp, max_hp)
	Events.player_hurt.emit(amount)
	_play_flash()


## 지형 피해: 무적·깜빡임은 건드리지 않고 체력만 깎는다. 0이 되면 죽는다.
func _environment_damage(amount: int) -> void:
	_lose_hp(amount)
	if _hp <= 0:
		_die()


func _take_damage(amount: int, from: Vector2) -> void:
	_invuln_left = hurt_invuln_time
	_blink_left = hurt_invuln_time
	_lose_hp(amount)
	damaged.emit(from)
	if _hp <= 0:
		_die()


## 불 지형 위에 서 있으면 주기마다 최대 체력 비율만큼 화상(무적·깜빡임은 건드리지 않는다. 회피 무적 중엔 안 입는다).
func _update_burn(delta: float) -> void:
	var pct: float = terrain.burn_percent_at(global_position) if terrain != null else 0.0
	if pct <= 0.0 or _hp <= 0:
		_burn_left = 0.0
		return
	if _burn_left <= 0.0:
		_burn_left = terrain.burn_interval_at(global_position)
	_burn_left -= delta
	if _burn_left > 0.0 or _invuln_left > 0.0:
		return
	_burn_left = terrain.burn_interval_at(global_position)
	var amount: int = maxi(1, roundi(max_hp * pct))
	_environment_damage(amount)


## 독 지형 위에 서 있으면 주기마다 독이 한 겹 쌓이고 겹 수 × 비율만큼 입는다(벗어나면 겹이 사라진다. 회피 무적 중엔 안 입는다).
func _update_poison(delta: float) -> void:
	var zone: TerrainData = terrain.poison_terrain_at(global_position) if terrain != null and _hp > 0 else null
	if zone == null:
		_poison_stacks = 0
		_poison_left = 0.0
		return
	if _poison_left <= 0.0:
		_poison_left = zone.poison_interval
	_poison_left -= delta
	if _poison_left > 0.0 or _invuln_left > 0.0:
		return
	_poison_left = zone.poison_interval
	_poison_stacks = mini(_poison_stacks + 1, zone.poison_max_stacks)
	var amount: int = maxi(1, roundi(max_hp * zone.poison_percent * _poison_stacks))
	_environment_damage(amount)


func _play_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_set_flash(1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, hurt_flash_time)


func _set_flash(value: float) -> void:
	_flash_material.set_shader_parameter("flash_amount", value)


func _on_heal_granted(ratio: float) -> void:
	if _hp <= 0:
		return
	_hp = mini(max_hp, _hp + ceili(max_hp * ratio))
	Events.player_health_changed.emit(_hp, max_hp)


## 판을 끝낼지는 RunManager가 정한다. 여기서는 알리고 판정을 멈춘다.
func _die() -> void:
	set_physics_process(false)
	visual.visible = true
	died.emit()
	Events.player_died.emit()


## 보스에게 맞으면 boss_guard만큼 덜 아프다.
func _boss_scale(source: Enemy) -> float:
	return 1.0 - clampf(boss_guard, 0.0, 0.9) if source != null and source.data.is_boss else 1.0


func _on_enemy_died_boss_heal(data: EnemyData, _at: Vector2) -> void:
	if boss_heal > 0.0 and data != null and data.is_boss:
		Events.player_heal_granted.emit(boss_heal)


## 흡혈: 스킬 대미지(평타·반응 튀김 제외)의 일부를 회복한다(LifeSteal, 상한은 장신구 rules).
func _on_skill_damage_dealt(amount: int, is_boss: bool, _skill: SkillData) -> void:
	if life_steal <= 0.0 or _hp <= 0 or _hp >= max_hp:
		return
	var rules: AccessoryRules = AccessoryBonus.RULES
	var gain: int = LifeSteal.heal(amount, life_steal, rules.life_steal_cap, max_hp, rules.life_steal_boss_hit_cap if is_boss else rules.life_steal_hit_cap, _steal_room)
	if gain <= 0:
		return
	_steal_room -= gain
	_hp = mini(max_hp, _hp + gain)
	Events.player_health_changed.emit(_hp, max_hp)
