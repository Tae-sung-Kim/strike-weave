class_name TrainingRoom
extends Node
# 책임: 연습장. 아레나가 준비되면 공격하지 않고 죽지 않는 허수아비를 놓고(왼쪽 하나, 오른쪽 뭉친 다섯) 제자리에 붙잡아 둔다. 기록 칸(TrainingPanel)도 띄운다.
# RunManager.training일 때 Arena가 붙인다. 웨이브를 시작하지 않으니 드랍·보상·기록은 생기지 않는다.

@export var dummy: EnemyData = preload("res://data/enemies/training_dummy.tres")
@export var spots: PackedVector2Array = [Vector2(190, 160), Vector2(450, 160), Vector2(474, 160), Vector2(450, 184), Vector2(450, 136), Vector2(470, 190)]

var arena: Arena
var _dummies: Array[Enemy] = []


func _ready() -> void:
	add_child(TrainingPanel.new())
	Events.arena_ready.connect(_place)


func _place() -> void:
	for at in spots:
		_dummies.append(arena.pool.acquire(dummy, at, arena.player))


## 끌어당기는 스킬에도 자리를 지킨다.
func _physics_process(_delta: float) -> void:
	for i in _dummies.size():
		_dummies[i].global_position = spots[i]
