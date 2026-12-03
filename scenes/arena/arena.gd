extends Node2D
# 책임: 적 생성, 전투, 클리어 판정. 다음에 무엇을 할지는 RunManager가 정하므로 시그널로만 알린다.
# 지금은 시험용 적만 만든다(웨이브 스포너 전 단계).

## 시험용 적 목록. 오른쪽에 세로로 줄지어 놓는다.
@export var test_enemies: Array[EnemyData] = []
@export var test_column_x: float = 480.0
@export var test_spacing: float = 60.0
## shortcut: 시험용 재등장. 웨이브 스포너가 생기면 이 기능을 지운다.
@export var test_enemy_respawn: bool = true
@export var test_enemy_respawn_delay: float = 1.0

@onready var player: Player = $Player


func _ready() -> void:
	if test_enemy_respawn:
		Events.enemy_died.connect(_on_enemy_died)
	for i in test_enemies.size():
		_spawn_test_enemy(i)


func _spawn_test_enemy(index: int) -> void:
	var data: EnemyData = test_enemies[index]
	assert(data.scene != null, "EnemyData.scene이 비어 있다")
	var enemy: Enemy = data.scene.instantiate() as Enemy
	enemy.data = data
	enemy.target = player
	var top: float = player.position.y - test_spacing * (test_enemies.size() - 1) / 2.0
	enemy.position = Vector2(test_column_x, top + test_spacing * index)
	add_child(enemy)


func _on_enemy_died(enemy_id: StringName) -> void:
	for i in test_enemies.size():
		if test_enemies[i].id == enemy_id:
			get_tree().create_timer(test_enemy_respawn_delay).timeout.connect(_spawn_test_enemy.bind(i))
			return
