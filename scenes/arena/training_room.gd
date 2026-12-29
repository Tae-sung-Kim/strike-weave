class_name TrainingRoom
extends Node
# 책임: 연습장. 아레나가 준비되면 죽지 않는 허수아비를 놓고(왼쪽 하나, 오른쪽 뭉친 다섯) 제자리에 붙잡아 둔다. 기록 칸(TrainingPanel)도 띄운다.
# 회피 연습용으로 허수아비도 공격한다: 노란 것은 내려찍기, 초록빛 도는 것(archer)은 쏘기. 대미지는 데이터에서 0이라 맞는 느낌만 난다.
# RunManager.training일 때 Arena가 붙인다. 웨이브를 시작하지 않으니 드랍·보상·기록은 생기지 않는다.

@export var dummy: EnemyData = preload("res://data/enemies/training_dummy.tres")
@export var archer: EnemyData = preload("res://data/enemies/training_dummy_archer.tres")
## spots 중 쏘는 허수아비 자리.
@export var archer_spots: PackedInt32Array = [2]
@export var spots: PackedVector2Array = [Vector2(190, 160), Vector2(450, 160), Vector2(474, 160), Vector2(450, 184), Vector2(450, 136), Vector2(470, 190)]

var arena: Arena
var _dummies: Array[Enemy] = []


func _ready() -> void:
	add_child(TrainingPanel.new())
	Events.arena_ready.connect(_place)


func _place() -> void:
	for i in spots.size():
		_dummies.append(arena.pool.acquire(archer if i in archer_spots else dummy, spots[i], arena.player))


## 끌어당기는 스킬에도 자리를 지킨다.
func _physics_process(_delta: float) -> void:
	for i in _dummies.size():
		_dummies[i].global_position = spots[i]
