class_name Projectile
extends Area2D
# 책임: 직선으로 날아가 플레이어에 닿으면 take_hit, 적에 닿으면 쏜 쪽이 준 on_hit(대미지는 쏜 쪽이 근접과 같은 함수로),
# 벽에 닿거나 수명이 끝나면 released로 풀(ProjectilePool)에 돌아간다.
# 누구를 맞힐지는 씬의 충돌 레이어·마스크로 정한다(적 투사체 = 마스크 player + wall, 플레이어 투사체 = enemy + wall).

## 다 쓰였다. 풀이 받아서 트리에서 뺀다.
signal released(projectile: Projectile)

## true = 처음 적에 닿은 그 물리 프레임에 같이 닿은 적도 모두 맞히고 사라진다(넓은 검기). false = 처음 한 마리만.
@export var hit_all_on_contact: bool = false

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 0
var _life_left: float = 0.0
var _active: bool = false
## 쏜 적(막으면 막힘 표시). 없어도 된다.
var _source: Enemy
## 쏠 때 쏜 적의 spawn_id. 쏜 적이 죽고 풀에서 다른 적으로 다시 쓰였으면 다르다.
var _source_id: int = 0
## 플레이어 투사체: 적을 맞혔을 때 부를 함수(enemy, 맞은 위치)와 더 지나갈 수 있는 적 수.
var _on_hit: Callable
var _pierce_left: int = 0
## 다 쓰였고 이번 프레임 끝에 사라진다(hit_all_on_contact).
var _spent: bool = false
## 장애물 레이어(32) 전용 이동 구간 검사.
var _sight: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(Vector2.ZERO, Vector2.ZERO, 32)

@onready var visual: Node2D = $Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## 쏜다. 위치·방향·속도·대미지·수명(초)·쏜 적.
func launch(from: Vector2, dir: Vector2, speed: float, damage: int, lifetime: float, source: Enemy = null) -> void:
	_source = source
	_source_id = source.spawn_id if source != null else 0
	global_position = from
	rotation = dir.angle()
	_velocity = dir.normalized() * speed
	_damage = damage
	_life_left = lifetime
	_active = true
	if source != null and visual is EnemyBulletLook:
		(visual as EnemyBulletLook).show_for(source.data)
	# 꼬리 파티클(월드 좌표)은 풀에서 다시 쓸 때 옛 자리 입자가 남지 않게 비우고 새로 시작.
	for child in get_children():
		if child is CPUParticles2D:
			child.restart()
	set_deferred("monitoring", true)


## 플레이어 스킬 투사체. on_hit(enemy: Enemy, at: Vector2)로 대미지를 맡기고 pierce마리 더 지나간다. color = 스킬 색.
func launch_skill(from: Vector2, dir: Vector2, speed: float, lifetime: float, pierce: int, color: Color, on_hit: Callable) -> void:
	launch(from, dir, speed, 0, lifetime)
	_on_hit = on_hit
	_pierce_left = pierce
	visual.modulate = color


## 풀에서 다시 꺼낼 때와 돌아갈 때 처음 상태로.
func reset() -> void:
	_active = false
	_source = null
	_on_hit = Callable()
	_pierce_left = 0
	_spent = false
	_velocity = Vector2.ZERO
	_damage = 0
	_life_left = 0.0
	visual.position = Vector2.ZERO
	visual.rotation = 0.0
	visual.scale = Vector2.ONE
	visual.modulate = Color.WHITE


func _physics_process(delta: float) -> void:
	if not _active:
		return
	# 장애물은 Area 겹침이 아니라 이동 구간 레이캐스트로 막는다(빠른 투사체가 얇게 스쳐도 확실히).
	_sight.from = global_position
	_sight.to = global_position + _velocity * delta
	if not get_world_2d().direct_space_state.intersect_ray(_sight).is_empty():
		finish()
		return
	global_position += _velocity * delta
	_life_left -= delta
	if _life_left <= 0.0:
		finish()


func _on_body_entered(body: Node2D) -> void:
	if not _active:
		return
	var enemy: Enemy = body as Enemy
	if enemy != null and _on_hit.is_valid():
		# Area2D는 들어올 때 한 번만 알리므로 같은 적을 두 번 맞히지 않는다.
		_on_hit.call(enemy, global_position)
		if _spent:
			return
		if _pierce_left > 0:
			_pierce_left -= 1
			return
		if hit_all_on_contact:
			# 같은 프레임에 들어온 다른 적의 알림을 받은 뒤 사라진다.
			_spent = true
			_velocity = Vector2.ZERO
			_finish_spent.call_deferred()
			return
		finish()
		return
	var player: Player = body as Player
	if player != null:
		# 무적(회피)이면 그대로 지나가고, 맞거나 막히면 사라진다.
		var source: Enemy = _source if is_instance_valid(_source) and _source.spawn_id == _source_id else null
		if player.take_hit(_damage, global_position, source) == PlayerHealth.HitResult.IGNORED:
			return
	finish()


## 지연 호출 사이에 벽·수명으로 끝나 풀에서 다시 꺼냈다면(reset으로 _spent = false) 새로 쏜 것을 끝내지 않는다.
func _finish_spent() -> void:
	if _spent:
		finish()


## 날아가는 중인가(다 쓰여 풀로 돌아가는 중이면 false).
func is_flying() -> bool:
	return _active


## 사라진다(맞음·벽·수명, 완벽 회피, 방이 끝나 풀이 치울 때).
func finish() -> void:
	# 지연 호출(hit_all_on_contact)과 벽·수명이 겹쳐도 한 번만 풀로 돌아간다.
	if not _active:
		return
	_active = false
	set_deferred("monitoring", false)
	released.emit(self)
