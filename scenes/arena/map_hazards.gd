class_name MapHazards
extends Node2D
# 책임: 방마다 물웅덩이를 무작위로 놓고(HazardField 갱신), 나무 그림자에 처음 들어간 플레이어를 한 번 회복시킨다(나무는 잎이 시듦).
# Arena가 코드로 붙이고 rebuild(), set_trees()를 부른다.

const DATA: HazardData = preload("res://data/hazards/puddle.tres")

var field: HazardField = HazardField.new()
var player: Node2D
var _puddles: Array[Node] = []
var _trees: Array[TreeObstacle] = []


## 웅덩이를 새로 놓는다. taken = 이미 놓인 장애물 위치(간격 계산), inside = 놓을 수 있는 자리 판정(방 모양).
func rebuild(area: Rect2, center: Vector2, taken: Array[Vector2], inside: Callable) -> void:
	for p in _puddles:
		p.queue_free()
	_puddles.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var count: int = rng.randi_range(DATA.count_min, maxi(DATA.count_min, DATA.count_max))
	var centers: Array[Vector2] = ObstaclePlacer.place(count, area, center, 0.0, DATA.min_gap, taken, rng, 30, inside)
	for c in centers:
		var patch: PuddlePatch = PuddlePatch.new()
		add_child(patch)
		patch.position = c
		patch.setup(DATA)
		_puddles.append(patch)
	field.set_zones(centers, DATA.radius, DATA.slow)


## 이번 방의 나무들(그림자 회복 대상).
func set_trees(trees: Array[TreeObstacle]) -> void:
	_trees = trees


func _physics_process(_delta: float) -> void:
	if player == null or DATA.tree_heal_ratio <= 0.0:
		return
	for tree in _trees:
		if is_instance_valid(tree) and not tree.used and tree.shade_covers(player.global_position):
			tree.mark_used()
			Events.player_heal_granted.emit(DATA.tree_heal_ratio)
