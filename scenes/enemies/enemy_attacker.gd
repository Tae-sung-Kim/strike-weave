class_name EnemyAttacker
extends Node2D
# 책임: 적의 추적 → 준비(예고) → 공격 → 쉬기 상태와 예고 그림(돌진 선, 내려찍기 원, 몸 부풂·붉어짐).
# 이동은 이번 프레임 속도만 Enemy에 돌려주고, 내려찍기는 slammed, 쏘기·원형 탄은 shot, 소환은 summoned, 지형 깔기는 patched로 알린다(실제 판정·발사·소환은 Enemy).
# 공격 목록(cycle)이 있으면 쉬기가 끝날 때마다 다음 공격으로 바꾼다.

signal slammed(radius: float, damage: int)
signal shot(dir: Vector2, attack: EnemyAttack)
signal summoned(attack: EnemyAttack)
## 순간이동: offset만큼 옮긴 뒤 그 자리에서 내려찍는다(Enemy가 옮기고 slammed와 같은 판정).
signal blinked(offset: Vector2, radius: float, damage: int)
## 속성 지형 깔기: 예고한 자리(적 기준 offset). Enemy가 Arena에 알린다.
signal patched(offset: Vector2, attack: EnemyAttack)

enum State { CHASE, WINDUP, ACTIVE, RECOVER }

## 준비 중 부풀고 붉어질 몸. Enemy 씬에서 연결한다(Visual의 Tween과 겹치지 않게 Body를 쓴다).
@export var body: Node2D
@export var windup_color: Color = Color(1.0, 0.25, 0.2)
## 준비 중 몸이 붉어지는 정도(0~1)와 부푸는 배율.
@export var windup_tint: float = 0.6
@export var windup_swell: float = 1.2
@export var windup_pulses: int = 3
@export var telegraph_color: Color = Color(1.0, 0.2, 0.2, 0.7)
@export var telegraph_fill_color: Color = Color(1.0, 0.2, 0.2, 0.3)
@export var telegraph_width: float = 2.0
## 예고 그림의 그리는 순서: 스킬 이펙트(0~5)보다 위, 숫자·글자(10)보다 아래라 화려한 이펙트에 가려지지 않는다.
@export var telegraph_z: int = 6
@export var ring_width: float = 1.0
@export var circle_points: int = 24

## 준비·쉬기 시간을 이 값으로 나눈다(보스 단계). reset에서 1로 돌아간다.
var speed_scale: float = 1.0
## 지금 공격을 시작해도 되는지 묻는 함수(몫 → bool). EnemyPool이 넣는다. 비어 있으면 늘 시작한다(보스).
var take_turn: Callable

var _attack: EnemyAttack
var _cycle: Array[EnemyAttack] = []
var _cycle_index: int = 0
var _state: State = State.CHASE
var _timer: float = 0.0
var _dir: Vector2 = Vector2.RIGHT
var _dash_left: float = 0.0
## 순간이동 목적지(준비 시작 때 타깃 자리, 적 기준).
var _blink_offset: Vector2 = Vector2.ZERO
var _body_tween: Tween
var _fill_tween: Tween
var _line: Line2D
var _ring: Line2D
var _fill: Polygon2D


func _ready() -> void:
	_line = Line2D.new()
	_line.width = telegraph_width
	_line.default_color = telegraph_color
	_line.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	add_child(_line)
	_ring = Line2D.new()
	_ring.width = ring_width
	_ring.default_color = telegraph_color
	_ring.closed = true
	add_child(_ring)
	_fill = Polygon2D.new()
	_fill.color = telegraph_fill_color
	add_child(_fill)
	for shape: Node2D in [_line, _ring, _fill]:
		shape.z_index = telegraph_z
	_hide_telegraphs()


## 공격(또는 차례로 쓸 공격 목록 cycle)을 정하고 처음 상태로 되돌린다. 풀에서 다시 꺼낼 때와 죽을 때 부른다.
func reset(attack: EnemyAttack, cycle: Array[EnemyAttack] = []) -> void:
	# 복사해서 쓴다: 보스 단계가 돌림에 공격을 더해도 원본 .tres는 그대로.
	_cycle = cycle.duplicate()
	_cycle_index = 0
	speed_scale = 1.0
	_state = State.CHASE
	_timer = 0.0
	_dash_left = 0.0
	_kill(_body_tween)
	_kill(_fill_tween)
	body.scale = Vector2.ONE
	body.modulate = Color.WHITE
	if _line != null:
		_hide_telegraphs()
		_fill.scale = Vector2.ONE
	_set_attack(cycle[0] if not cycle.is_empty() else attack)


func _set_attack(attack: EnemyAttack) -> void:
	_attack = attack
	if attack != null and _uses_circle(attack) and _ring != null:
		var pts: PackedVector2Array = []
		for i in circle_points:
			pts.append(Vector2.from_angle(TAU * i / circle_points) * attack.slam_radius)
		_ring.points = pts
		_fill.polygon = pts


func _uses_circle(attack: EnemyAttack) -> bool:
	return attack.kind in [EnemyAttack.Kind.SLAM, EnemyAttack.Kind.RING, EnemyAttack.Kind.SUMMON, EnemyAttack.Kind.BLINK, EnemyAttack.Kind.PATCH]


## 돌진 중에는 닿으면 대미지가 들어간다.
func is_dashing() -> bool:
	return _state == State.ACTIVE and _attack != null and _attack.kind == EnemyAttack.Kind.DASH


func is_winding_up() -> bool:
	return _state == State.WINDUP


## 예고부터 쉬기가 끝날 때까지 차지하는 몫, 아니면 0. 쉬기도 세야 앞 공격이 끝나자마자 다음 적이 이어 공격하지 않는다.
func turn_in_use() -> int:
	return 0 if _state == State.CHASE or _attack == null else _attack.turn_cost


## 예고 중이면 끊고 쉬기로 보낸다.
func interrupt() -> void:
	if _state != State.WINDUP:
		return
	_kill(_body_tween)
	_kill(_fill_tween)
	body.scale = Vector2.ONE
	body.modulate = Color.WHITE
	_hide_telegraphs()
	_start_recover()


## 예고든 돌진이든 끊고 쉬기로 보낸다(기둥에 박음).
func stop() -> void:
	interrupt()
	if is_dashing():
		_dash_left = 0.0
		_start_recover()


func contact_damage() -> int:
	return _attack.damage if is_dashing() else 0


## 이번 프레임 이동 속도(넉백 제외). to_target = 타깃까지 벡터, speed = 추적 속도.
func update(delta: float, to_target: Vector2, speed: float) -> Vector2:
	match _state:
		State.CHASE:
			if _attack != null and to_target.length() <= _attack.trigger_range:
				# 차례가 아니면 사거리 안에서 멈춰 기다린다.
				if not take_turn.is_valid() or take_turn.call(_attack.turn_cost):
					_start_windup(to_target)
				return Vector2.ZERO
			return to_target.normalized() * speed
		State.WINDUP:
			_timer -= delta
			if _timer <= 0.0:
				_start_active()
			return Vector2.ZERO
		State.ACTIVE:
			_dash_left -= _attack.dash_speed * delta
			if _dash_left <= 0.0:
				_start_recover()
				return Vector2.ZERO
			return _dir * _attack.dash_speed
		_:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.CHASE
				if not _cycle.is_empty():
					_cycle_index = (_cycle_index + 1) % _cycle.size()
					_set_attack(_cycle[_cycle_index])
			return Vector2.ZERO


func _start_windup(to_target: Vector2) -> void:
	_state = State.WINDUP
	_timer = _attack.windup_time / speed_scale
	_dir = to_target.normalized() if to_target != Vector2.ZERO else Vector2.RIGHT
	# 몸: 부풀었다 줄기를 windup_pulses번 반복하며 점점 붉어진다(Tween 하나로).
	_kill(_body_tween)
	_body_tween = create_tween()
	_body_tween.tween_method(_set_windup, 0.0, 1.0, _timer)
	if _attack.kind == EnemyAttack.Kind.DASH:
		_line.points = PackedVector2Array([Vector2.ZERO, _dir * _attack.dash_distance])
		_line.show()
	elif _attack.kind == EnemyAttack.Kind.SHOOT:
		_line.points = PackedVector2Array([Vector2.ZERO, _dir * _attack.aim_line_length])
		_line.show()
	else:
		# 순간이동은 원을 타깃 자리에 찍는다(그 자리로 간다).
		_blink_offset = to_target if _attack.kind in [EnemyAttack.Kind.BLINK, EnemyAttack.Kind.PATCH] else Vector2.ZERO
		_ring.position = _blink_offset
		_fill.position = _blink_offset
		_ring.show()
		_fill.show()
		_fill.scale = Vector2.ZERO
		_kill(_fill_tween)
		_fill_tween = create_tween()
		_fill_tween.tween_property(_fill, "scale", Vector2.ONE, _timer)


func _set_windup(t: float) -> void:
	body.scale = Vector2.ONE * (1.0 + (windup_swell - 1.0) * absf(sin(t * windup_pulses * PI)))
	body.modulate = Color.WHITE.lerp(windup_color, windup_tint * t)


func _start_active() -> void:
	_kill(_body_tween)
	body.scale = Vector2.ONE
	body.modulate = Color.WHITE
	_hide_telegraphs()
	if _attack.kind == EnemyAttack.Kind.DASH:
		_state = State.ACTIVE
		_dash_left = _attack.dash_distance
	elif _attack.kind == EnemyAttack.Kind.SHOOT:
		for d in _attack.shot_dirs(_dir):
			shot.emit(d, _attack)
		_start_recover()
	elif _attack.kind == EnemyAttack.Kind.RING:
		for i in _attack.ring_count:
			shot.emit(_dir.rotated(TAU * i / _attack.ring_count), _attack)
		_start_recover()
	elif _attack.kind == EnemyAttack.Kind.BLINK:
		blinked.emit(_blink_offset, _attack.slam_radius, _attack.damage)
		_start_recover()
	elif _attack.kind == EnemyAttack.Kind.SUMMON:
		summoned.emit(_attack)
		_start_recover()
	elif _attack.kind == EnemyAttack.Kind.PATCH:
		patched.emit(_blink_offset, _attack)
		_start_recover()
	else:
		slammed.emit(_attack.slam_radius, _attack.damage)
		_start_recover()


func _start_recover() -> void:
	_state = State.RECOVER
	_timer = _attack.recover_time / speed_scale


func _hide_telegraphs() -> void:
	_line.hide()
	_ring.hide()
	_fill.hide()


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


## 돌림에 공격을 더한다(보스 단계). 돌림이 없던 적은 지금 공격과 번갈아 쓴다.
func add_cycle_attack(attack: EnemyAttack) -> void:
	if _cycle.is_empty() and _attack != null:
		_cycle.append(_attack)
	_cycle.append(attack)
