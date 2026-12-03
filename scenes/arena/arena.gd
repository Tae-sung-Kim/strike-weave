extends Node2D
# 책임: 적 생성, 전투, 클리어 판정. 다음에 무엇을 할지는 RunManager가 정하므로 시그널로만 알린다.
# 지금은 시험용 적 1마리만 만든다(웨이브 스포너 전 단계).

@export var test_enemy: EnemyData
@export var test_enemy_position: Vector2 = Vector2(480, 180)
## shortcut: 시험용 재등장. 웨이브 스포너가 생기면 이 기능을 지운다.
@export var test_enemy_respawn: bool = true
@export var test_enemy_respawn_delay: float = 1.0

@onready var player: Player = $Player


func _ready() -> void:
	if test_enemy == null:
		return
	if test_enemy_respawn:
		Events.enemy_died.connect(_on_enemy_died)
	_spawn_test_enemy()


func _spawn_test_enemy() -> void:
	assert(test_enemy.scene != null, "EnemyData.scene이 비어 있다")
	var enemy: Enemy = test_enemy.scene.instantiate() as Enemy
	enemy.data = test_enemy
	enemy.target = player
	enemy.position = test_enemy_position
	add_child(enemy)


func _on_enemy_died(_enemy_id: StringName) -> void:
	get_tree().create_timer(test_enemy_respawn_delay).timeout.connect(_spawn_test_enemy)
