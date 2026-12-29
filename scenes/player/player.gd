class_name Player
extends CharacterBody2D
# 책임: 이동·회피 입력, 마우스 조준, 평타·스킬 입력(쿨타임, 모션 잠금), 걷기 bob 연출(Visual만 움직임).
# 스킬 실행(판정·이펙트·돌진·막기)은 자식 SkillCaster가 한다.

## 몸 충돌 레이어 번호. 회피 중에는 둘 다 끈다: 내가 적에 막히지 않고, 적도 나를 피해 밀려나지 않게.
const PLAYER_LAYER: int = 1
const ENEMY_LAYER: int = 2
## 스킬 칸 입력 액션. 0번 = Q, 1번 = W, 2번 = E, 3번 = R, 4번 = F. 칸 수의 기준이다.
const SKILL_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"skill_4", &"skill_5"]

@export var move_speed: float = 120.0
@export var weapon: WeaponData
## 스킬 칸. 0번 = Q, 1번 = W, 2번 = E, 3번 = R, 4번 = F. null = 빈 칸. RunManager가 skill_slots_changed로 넣어 준다.
var skills: Array[SkillData] = []
## 순서 콤보 규칙 표.
@export var combo_table: ComboTable
## 공격이 맞는 레이어(기본: enemy).
@export_flags_2d_physics var hit_mask: int = 2

@export_group("Walk Bob")
@export var bob_height: float = 2.0
@export var bob_half_time: float = 0.12
## 눈이 조준 방향으로 움직이는 거리(px).
@export var eye_look: float = 1.2
@export var squash_amount: float = 0.08

@export_group("Hurt")
## 체력·무적·번쩍임은 Hurtbox(PlayerHealth)에 있다. 여기는 이동에 관한 것만.
@export var hurt_knockback: float = 160.0
@export var hurt_knockback_decay: float = 900.0

@export_group("Dodge")
@export var dodge_speed: float = 360.0
@export var dodge_time: float = 0.18
@export var dodge_cooldown: float = 1.2
## 회피 시작부터 무적 시간(초).
@export var dodge_invuln_time: float = 0.2
## 회피 중 Visual 모양(납작하게)과 투명도.
@export var dodge_squash: Vector2 = Vector2(1.3, 0.7)
@export var dodge_alpha: float = 0.5
## 완벽 회피로 지운 적 투사체가 터지는 색.
@export var bullet_break_color: Color = Color(0.55, 0.9, 1.0)
## 회피 시작 시 납작해지는 데 걸리는 시간 = dodge_time × 이 비율.
@export var dodge_squash_ratio: float = 0.3


var aim_angle: float = 0.0
var _pad: PadAim

## 무기 능력치 배율 + 강화 단계 보너스(판 시작 때 정함).
var _move_scale: float = 1.0
var _shock: PlayerShock = PlayerShock.new()
var _shock_fx: ShockFx
var _attack_scale: float = 1.0
## 스킬 동작 속도: 무기 강화와 장신구의 공격 속도만(무기 고유 배율은 평타에만).
var _skill_scale: float = 1.0
var _is_moving: bool = false
var _visual_tween: Tween
var _motion_left: float = 0.0
## 지금 모션 전체 길이와 그 스킬의 캔슬 지점(ActionCancel). 못 쓴 입력은 _buffer가 잠깐 기억한다.
var _motion_total: float = 0.0
var _cancel_point: float = 1.0
var _buffer: InputBuffer = InputBuffer.new()
var _cooldowns: Array[float] = []
var _dodge_left: float = 0.0
var _dodge_cooldown_left: float = 0.0
var _dodge_dir: Vector2 = Vector2.RIGHT
var _dead: bool = false
var _knockback: Vector2 = Vector2.ZERO
var _leap_tween: Tween
## 도약 전 몸·칼 높이(돌아올 자리).
## 적 체력 배율(보스 러시는 무기 강화 비율 포함). 판 시작 때 정하고 Arena가 적 풀에 넘긴다.
var enemy_power: float = 1.0
## 무기 강화를 뺀 적 강함(각성). 공격력은 이것과 단계로만 정한다: 강화할수록 더 아프게 맞지 않게.
var enemy_strength: float = 1.0
var _body_y: float = 0.0
var _pivot_y: float = 0.0

@onready var visual: Node2D = $Visual
@onready var body: Node2D = $Visual/Body
@onready var eyes: Node2D = $Visual/Body/Head/Eyes
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var caster: SkillCaster = $SkillCaster
@onready var weapon_visual: WeaponVisual = $WeaponVisual
@onready var outfit: PlayerOutfit = $PlayerOutfit
@onready var outfit_tiers: OutfitTiers = $OutfitTiers
@onready var health: PlayerHealth = $Hurtbox
@onready var mover: MouseMover = $MouseMover
@onready var motion_fx: PlayerMotionFx = $MotionFx


func _ready() -> void:
	# 여기서 만든다: 겉모습만 빌리는 화면(메뉴)은 트리에 넣지 않아 미리 만들면 안 지워진다.
	_pad = PadAim.new()
	add_child(_pad)
	Events.wave_started.connect(_on_wave_started_reset_cooldowns)
	Events.cooldowns_cut.connect(_on_cooldowns_cut)
	_shock_fx = ShockFx.new()
	_shock_fx.position = Vector2(0, -6)
	$Visual.add_child(_shock_fx)
	# 메인 화면에서 고른 무기(없으면 씬의 기본 무기).
	var chosen: WeaponData = WeaponSelect.pick(RunManager.run_data().weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())
	if chosen != null:
		weapon = chosen
	assert(weapon != null and weapon.basic_attack != null and combo_table != null, "Player에 weapon(basic_attack 포함)과 combo_table .tres를 연결해야 한다")
	caster.weapon = weapon
	# 판 밖 강화 단계는 판 시작 때 한 번 읽는다(판 중에는 바뀌지 않는다).
	var level: int = SaveManager.get_weapon_level(weapon)
	# 장비한 장신구 능력치(판 시작 때 한 번 읽는다).
	var gear: Array[AccessoryData] = RunManager.run_data().accessories
	var owned: Array = SaveManager.get_accessory_items()
	var worn: Dictionary = SaveManager.get_equipped_accessories()
	caster.damage = roundi(WeaponUpgrade.damage(weapon, level) * (1.0 + AccessoryBonus.total(gear, owned, worn, AccessoryBonus.DAMAGE)))
	caster.bonus_chain_time = WeaponBonus.total(weapon, level, WeaponBonus.CHAIN_TIME) + AccessoryBonus.total(gear, owned, worn, AccessoryBonus.CHAIN_TIME)
	caster.bonus_trait = WeaponBonus.total(weapon, level, WeaponBonus.TRAIT)
	caster.bonus_boss_damage = AccessoryBonus.total(gear, owned, worn, AccessoryBonus.BOSS_DAMAGE)
	caster.bonus_element = AccessoryBonus.element_bonus(owned, worn)
	health.boss_guard = AccessoryBonus.total(gear, owned, worn, AccessoryBonus.BOSS_GUARD)
	health.boss_heal = AccessoryBonus.total(gear, owned, worn, AccessoryBonus.BOSS_HEAL)
	health.life_steal = AccessoryBonus.total(gear, owned, worn, AccessoryBonus.LIFE_STEAL)
	caster.bonus_focus_max = WeaponBonus.total(weapon, level, WeaponBonus.FOCUS_MAX)
	_move_scale = weapon.move_speed_scale + WeaponBonus.total(weapon, level, WeaponBonus.MOVE) + AccessoryBonus.total(gear, owned, worn, AccessoryBonus.MOVE)
	_attack_scale = weapon.attack_speed_scale + WeaponBonus.total(weapon, level, WeaponBonus.ATTACK_SPEED) + AccessoryBonus.total(gear, owned, worn, AccessoryBonus.ATTACK_SPEED)
	_skill_scale = 1.0 + _attack_scale - weapon.attack_speed_scale
	dodge_speed = weapon.dodge_speed
	dodge_time = weapon.dodge_time
	dodge_cooldown = weapon.dodge_cooldown * (1.0 - AccessoryBonus.total(gear, owned, worn, AccessoryBonus.DODGE_CD))
	health.set_max_hp(roundi(health.max_hp * weapon.max_hp_scale * (1.0 + AccessoryBonus.total(gear, owned, worn, AccessoryBonus.MAX_HP))))
	dodge_invuln_time = weapon.dodge_invuln_time
	# 무기 강화 보정과 시련·각성 보너스는 곱하지 않고 더한다(둘 다 높을 때 적이 지나치게 세지지 않게).
	enemy_strength = 1.0 + RunManager.mode().power_bonus(RunManager.tier_index(), RunManager.tier())
	enemy_power = (1.0 if RunManager.mode().stage_spec != null else WeaponUpgrade.enemy_power(weapon, level)) + enemy_strength - 1.0
	set_enemy_depth(1.0)
	var looks: Array[LookData] = RunManager.look()
	weapon_visual.skin = LookSelect.worn_in(looks, LookData.Slot.WEAPON_SKIN)
	weapon_visual.apply_shape(weapon)
	outfit.apply(weapon.outfit, looks)
	outfit_tiers.apply(level, weapon.outfit)
	motion_fx.build_ghosts()
	caster.effects.trail = weapon_visual.apply(level)
	caster.effects.weapon_level = level
	caster.hit_spark = weapon_visual.hit_spark
	caster.hit_burst = weapon_visual.hit_burst
	caster.hit_burst_size = weapon_visual.hit_burst_size
	caster.hit_color = weapon_visual.hit_color
	caster.combo_table = combo_table
	caster.hit_mask = hit_mask
	health.block_filter = _try_block
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	health.projectile_dodged.connect(_on_projectile_dodged)
	caster.leap_started.connect(_on_leap_started)
	_body_y = body.position.y
	_pivot_y = weapon_pivot.position.y
	Events.skill_slots_changed.connect(_on_skill_slots_changed)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var aim_at: Vector2 = _pad.point(global_position, get_global_mouse_position(), aim_angle)
	aim_angle = (aim_at - global_position).angle()
	caster.aim_point = aim_at
	weapon_pivot.rotation = aim_angle
	eyes.position = Vector2.from_angle(aim_angle) * eye_look
	_tick_timers(delta)
	_record_inputs()
	# 돌진 베기 중에는 미끄러지기만 한다(회피로 끊을 수 있다).
	var dash: Vector2 = caster.update(delta, aim_angle)

	# 번개 지형 위에서 주기마다 감전(경직), 회피 중에는 걸리지 않는다. 감전 중에는 몸이 노랗게 깜빡인다.
	_shock.update(delta, health.terrain.shock_terrain_at(global_position) if health.terrain != null and _dodge_left <= 0.0 else null)
	visual.modulate = _shock.tint(visual.modulate.a)
	_shock_fx.tick(_shock.is_shocked(), delta)
	if _shock.is_shocked():
		_shock.tick(delta)
		velocity = _knockback
		_knockback = _knockback.move_toward(Vector2.ZERO, hurt_knockback_decay * delta)
		move_and_slide()
		return

	# 회피 중에는 이동·공격·스킬 입력을 받지 않는다(벽에는 부딪힌다).
	if _dodge_left > 0.0:
		_dodge_left -= delta
		velocity = _dodge_dir * dodge_speed
		move_and_slide()
		motion_fx.dodge_tick(delta)
		if _dodge_left <= 0.0:
			_end_dodge()
		return

	# 회피는 모션 중에도 나간다(모션 취소). 커서 방향, 구른 뒤에는 목적지를 지운다.
	# 접촉 판정은 자식 Hurtbox가 이 뒤에 한다.
	if _dodge_cooldown_left <= 0.0 and _buffer.consume(&"dodge", _now(), Feel.config.input_buffer_time):
		mover.clear()
		_start_dodge()
		return
	if caster.is_dashing():
		velocity = dash
		move_and_slide()
		motion_fx.dash_tick(delta)
		return

	# 스킬은 모션이 캔슬 지점을 지나면, 평타는 모션이 끝나야 나간다.
	if ActionCancel.can_act(_motion_left, _motion_total, _cancel_point):
		_read_skill_input()
	if _motion_left <= 0.0:
		_read_basic_input()
	# 평타·스킬 모션 중에는 제자리에 선다. 좌클릭을 누르고 있으면 모션이 끝난 뒤 다시 걷는다.
	var direction: Vector2 = Vector2.ZERO if _motion_left > 0.0 else mover.read_direction(global_position, get_global_mouse_position())
	var ground: float = health.terrain.speed_scale_at(global_position) if health.terrain != null else 1.0
	var push: Vector2 = health.terrain.push_at(global_position) if health.terrain != null and _dodge_left <= 0.0 else Vector2.ZERO
	velocity = direction * move_speed * _move_scale * ground + _knockback + push
	_knockback = _knockback.move_toward(Vector2.ZERO, hurt_knockback_decay * delta)
	move_and_slide()
	var moving: bool = mover.update_blocked(direction, get_real_velocity() - _knockback - push, move_speed * _move_scale * ground)
	motion_fx.run_tick(delta, moving)
	if moving != _is_moving:
		_is_moving = moving
		if moving:
			_start_walk_bob()
		else:
			_stop_walk_bob()


## 스킬이 평타보다 먼저다. 쓰면 목적지를 지우고 제자리에서 친다. 누른 입력은 input_buffer_time 동안 기억한다.
func _read_skill_input() -> void:
	var now: float = _now()
	var window: float = Feel.config.input_buffer_time
	for i in mini(skills.size(), SKILL_ACTIONS.size()):
		if skills[i] != null and _cooldowns[i] <= 0.0 and _buffer.consume(SKILL_ACTIONS[i], now, window):
			_cooldowns[i] = skills[i].cooldown
			Events.skill_used.emit(i, skills[i].cooldown)
			mover.clear()
			motion_fx.lunge(aim_angle, skills[i].lunge_distance)  # 도약이면 leap_started에서 끊긴다
			caster.effects.speed = _skill_scale
			_begin_motion(_skill_time(caster.use(skills[i], aim_angle), skills[i]), skills[i])
			return


## 평타는 누르고 있으면 모션이 끝날 때마다 다시 친다(엄지 연타 피로를 줄인다).
func _read_basic_input() -> void:
	if Input.is_action_pressed("attack"):
		Events.basic_attack_used.emit()
		mover.clear()
		motion_fx.lunge(aim_angle, weapon.basic_attack.lunge_distance)
		caster.effects.speed = _attack_scale
		_begin_motion(caster.use(weapon.basic_attack, aim_angle) / _attack_scale, weapon.basic_attack)


## 공격 속도로 줄인 스킬 동작 시간. 돌진·모으기·막기 시간은 그대로 두고 동작(motion_time)만 줄인다.
func _skill_time(total: float, skill: SkillData) -> float:
	if skill.action == SkillData.Action.BLOCK:
		return total
	return total - skill.motion_time * (1.0 - 1.0 / _skill_scale)


## 이번 모션의 길이와 캔슬 지점을 기억한다.
func _begin_motion(time: float, skill: SkillData) -> void:
	_motion_left = time
	_motion_total = time
	_cancel_point = skill.effective_cancel_point()
	motion_fx.strike(skill, aim_angle, time)


## 이번 프레임에 누른 스킬·회피 입력을 버퍼에 적는다.
func _record_inputs() -> void:
	var now: float = _now()
	for action in SKILL_ACTIONS:
		if Input.is_action_just_pressed(action):
			_buffer.press(action, now)
	if Input.is_action_just_pressed("dodge"):
		_buffer.press(&"dodge", now)


## 실제 시간(초). 히트스톱으로 게임이 느려져도 버퍼 창은 그대로 흐른다.
func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## 적 공격력을 정한다. depth = 단계에 따른 적 강함(단계 모드가 아니면 1).
func set_enemy_depth(depth: float) -> void:
	var run: RunData = RunManager.run_data()
	health.enemy_power = DamageCalc.enemy_attack_power(enemy_strength * minf(depth, run.enemy_attack_depth_cap), run.enemy_attack_growth)


func _tick_timers(delta: float) -> void:
	_motion_left = maxf(0.0, _motion_left - delta)
	_dodge_cooldown_left = maxf(0.0, _dodge_cooldown_left - delta)
	for i in _cooldowns.size():
		_cooldowns[i] = maxf(0.0, _cooldowns[i] - delta)


## 커서 방향으로 구른다. 진행 중인 모션과 베기 이펙트는 끊는다.
func _start_dodge() -> void:
	# 패드는 스틱 방향(없으면 가까운 적 반대쪽)으로, 마우스는 무기별 기본 방향(조준 기준)으로 피한다.
	var pad_dir: Vector2 = _pad.dodge_direction(global_position)
	# 방향 키(키보드 이동)를 누르고 있으면 그 방향으로, 아니면 커서 방향(무기별).
	var held: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_dodge_dir = pad_dir if pad_dir != Vector2.ZERO else (held.normalized() if held != Vector2.ZERO else DodgeRule.direction(weapon.dodge_kind, aim_angle))
	motion_fx.start_dodge(_dodge_dir)
	_end_leap()
	_dodge_left = dodge_time
	set_collision_mask_value(ENEMY_LAYER, false)
	set_collision_layer_value(PLAYER_LAYER, false)
	health.grant_invuln(dodge_invuln_time)
	health.start_dodge_window(dodge_invuln_time)
	_dodge_cooldown_left = dodge_cooldown
	Events.dodge_used.emit(dodge_cooldown)
	_motion_left = 0.0
	caster.cancel()
	_kill_visual_tween()
	_visual_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_visual_tween.tween_property(visual, "position:y", 0.0, dodge_time * dodge_squash_ratio)
	_visual_tween.parallel().tween_property(visual, "scale", DodgeRule.squash(weapon.dodge_kind, dodge_squash), dodge_time * dodge_squash_ratio)
	_visual_tween.parallel().tween_property(visual, "modulate:a", DodgeRule.alpha(weapon.dodge_kind, dodge_alpha), dodge_time * dodge_squash_ratio)


## 순서 콤보를 맞히면 나머지 스킬 쿨타임이 줄어든다(방금 쓴 스킬과 회피는 그대로).
func _on_cooldowns_cut(ratio: float, used: SkillData) -> void:
	for i in _cooldowns.size():
		if skills[i] != null and skills[i] != used:
			_cooldowns[i] = maxf(0.0, _cooldowns[i] - skills[i].cooldown * ratio)


## 다음 단계가 시작되면 스킬·회피 쿨타임을 모두 초기화한다.
func _on_wave_started_reset_cooldowns(_wave_index: int, _total: int, _wave: WaveData) -> void:
	_cooldowns.fill(0.0)
	_dodge_cooldown_left = 0.0
	Events.cooldowns_reset.emit()


func _on_projectile_dodged(at: Vector2) -> void:
	if caster.effect_pool != null:
		caster.effect_pool.play(weapon_visual.hit_burst_scene, at, Vector2.ZERO, bullet_break_color, weapon_visual.hit_burst_size)


func _end_dodge() -> void:
	set_collision_mask_value(ENEMY_LAYER, true)
	set_collision_layer_value(PLAYER_LAYER, true)
	_kill_visual_tween()
	# 투명도는 바로 되돌린다(걷기 bob이 곧바로 이 Tween을 끊어도 반투명으로 남지 않게).
	visual.modulate.a = 1.0
	_visual_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_visual_tween.tween_property(visual, "scale", Vector2.ONE, bob_half_time)
	# 다음 프레임에 이동 중이면 걷기 bob이 다시 시작되도록 한다.
	_is_moving = false


## 칸이 바뀌어도 칸별 남은 쿨타임은 유지한다.
func _on_skill_slots_changed(new_skills: Array[SkillData]) -> void:
	skills = new_skills
	var old: int = _cooldowns.size()
	_cooldowns.resize(skills.size())
	for i in range(old, _cooldowns.size()):
		_cooldowns[i] = 0.0


## 적 공격이 맞혔다(무적·막기 처리는 PlayerHealth). source = 공격한 적(막으면 막힘 표시).
func take_hit(amount: int, from: Vector2, source: Enemy = null) -> PlayerHealth.HitResult:
	return health.take_hit(amount, from, source)


func _try_block(from: Vector2) -> bool:
	return caster.try_block(from, aim_angle)


func _on_damaged(from: Vector2) -> void:
	_knockback = from.direction_to(global_position) * hurt_knockback


## 움직임을 멈춘다. 알림은 PlayerHealth가, 판 종료는 RunManager가 한다.
func _on_died() -> void:
	_dead = true
	motion_fx.stop_pose()
	velocity = Vector2.ZERO
	caster.cancel()
	_end_leap()
	_kill_visual_tween()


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


## 도약: 몸(Body)과 칼(WeaponPivot)만 포물선으로 띄운다(그림자는 Visual에 남아 바닥). 나는 동안 적 몸을 뛰어넘는다.
func _on_leap_started(time: float, height: float) -> void:
	motion_fx.stop_lunge()
	_end_leap()
	set_collision_mask_value(ENEMY_LAYER, false)
	_leap_tween = create_tween()
	_leap_tween.tween_method(_set_leap_lift.bind(height), 0.0, 1.0, time)
	_leap_tween.tween_callback(_end_leap)


func _set_leap_lift(t: float, height: float) -> void:
	var lift: float = sin(t * PI) * height
	body.position.y = _body_y - lift
	weapon_pivot.position.y = _pivot_y - lift


## 도약을 끝내거나 끊는다(회피 등). 몸·칼 높이와 적 충돌을 되돌린다.
func _end_leap() -> void:
	if _leap_tween != null and _leap_tween.is_valid():
		_leap_tween.kill()
	body.position.y = _body_y
	weapon_pivot.position.y = _pivot_y
	if _dodge_left <= 0.0:
		set_collision_mask_value(ENEMY_LAYER, true)


func _kill_visual_tween() -> void:
	if _visual_tween != null and _visual_tween.is_valid():
		_visual_tween.kill()
