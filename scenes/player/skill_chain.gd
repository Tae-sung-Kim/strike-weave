class_name SkillChain
extends Node2D
# 책임: 번개 사슬(맞은 적에게서 근처 적으로 튐): 대상을 고르고 번개 선을 잠깐 그린다. 대미지 판정은 SkillCaster가 on_hit으로 한다.
# 월드 좌표로 그리려고 top_level.

@export var show_time: float = 0.18
@export var width: float = 2.0
## 번개가 꺾이는 폭(px).
@export var jag: float = 6.0

var _bolts: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	z_index = 5


## origin 적에게서 skill.chain_range 안의 다른 살아 있는 적에게 최대 skill.chain_count번 튄다. 튈 때마다 on_hit(대상, 몇 번째 튐(1부터))을 부른다.
func spread(origin: Enemy, skill: SkillData, hit_mask: int, on_hit: Callable) -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = skill.chain_range
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = hit_mask
	query.transform = Transform2D(0.0, origin.global_position)
	var targets: Array[Enemy] = []
	var points: Array[Vector2] = []
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var other: Enemy = hit["collider"] as Enemy
		if other != null and other != origin and not other.is_dead():
			targets.append(other)
			points.append(other.global_position)
	var from: Vector2 = origin.global_position
	var hop: int = 0
	for i in ChainPick.nearest(origin.global_position, points, skill.chain_count, skill.chain_range):
		hop += 1
		_add_bolt(from, points[i], skill.color())
		from = points[i]
		on_hit.call(targets[i], hop)


func _add_bolt(from: Vector2, to: Vector2, color: Color) -> void:
	var mid: Vector2 = (from + to) / 2.0 + (to - from).orthogonal().normalized() * randf_range(-jag, jag)
	_bolts.append({"points": PackedVector2Array([from, mid, to]), "color": color, "age": 0.0})
	queue_redraw()


func _process(delta: float) -> void:
	if _bolts.is_empty():
		return
	for bolt in _bolts:
		bolt["age"] += delta
	_bolts = _bolts.filter(func(b: Dictionary) -> bool: return b["age"] < show_time)
	queue_redraw()


func _draw() -> void:
	for bolt in _bolts:
		var t: float = bolt["age"] / show_time
		var color: Color = bolt["color"]
		draw_polyline(bolt["points"], Color(color.lightened(0.5), 1.0 - t), width)
