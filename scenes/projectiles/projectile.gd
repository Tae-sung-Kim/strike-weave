class_name Projectile
extends Area2D
# 책임: 직선으로 날아가 몸(플레이어)에 닿으면 take_hit, 벽에 닿거나 수명이 끝나면 released로 풀(ProjectilePool)에 돌아간다.
# 누구를 맞힐지는 씬의 충돌 레이어·마스크로 정한다(적 투사체 = enemy_projectile, 마스크 player + wall).

## 다 쓰였다. 풀이 받아서 트리에서 뺀다.
signal released(projectile: Projectile)

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 0
var _life_left: float = 0.0
var _active: bool = false
## 쏜 적(막으면 막힘 표시). 없어도 된다.
var _source: Enemy

@onready var visual: Node2D = $Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## 쏜다. 위치·방향·속도·대미지·수명(초)·쏜 적.
func launch(from: Vector2, dir: Vector2, speed: float, damage: int, lifetime: float, source: Enemy = null) -> void:
	_source = source
	global_position = from
	rotation = dir.angle()
	_velocity = dir.normalized() * speed
	_damage = damage
	_life_left = lifetime
	_active = true
	set_deferred("monitoring", true)


## 풀에서 다시 꺼낼 때와 돌아갈 때 처음 상태로.
func reset() -> void:
	_active = false
	_source = null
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
	global_position += _velocity * delta
	_life_left -= delta
	if _life_left <= 0.0:
		_finish()


func _on_body_entered(body: Node2D) -> void:
	if not _active:
		return
	var player: Player = body as Player
	if player != null:
		# 무적(회피)이면 그대로 지나가고, 맞거나 막히면 사라진다.
		var source: Enemy = _source if is_instance_valid(_source) else null
		if player.take_hit(_damage, global_position, source) == PlayerHealth.HitResult.IGNORED:
			return
	_finish()


func _finish() -> void:
	_active = false
	set_deferred("monitoring", false)
	released.emit(self)
