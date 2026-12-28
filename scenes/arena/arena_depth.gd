class_name ArenaDepth
extends Node
# 책임: 깊이 표현(그림만, 판정 없음): 발밑 그림자를 바닥 층으로 내리기, 뒤에 누가 있는 기둥·나무를 반투명하게, 바닥 셰이더에 플레이어·불 지형 빛 넘기기.
# 앞뒤 순서는 Arena의 Bodies(y_sort, z 1)가 정한다. Arena가 코드로 붙인다.

## Bodies(z 1) 안에서 이 값이면 바닥 층(z 0)에 그려진다.
const GROUND_Z: int = -1
## 셰이더 glows 배열 크기.
const MAX_GLOWS: int = 4

## 뒤에 누가 있을 때의 투명도와 바뀌는 빠르기(초당).
@export var hidden_alpha: float = 0.45
@export var fade_speed: float = 5.0
## 가림을 확인하는 간격(초).
@export var check_interval: float = 0.08

var player: Player
var pool: EnemyPool
var terrain: TerrainField
var floor_material: ShaderMaterial
## 이번 방의 지도 노드들(Arena.map_nodes, 배열 자체는 안 바뀌고 내용만 바뀐다).
var obstacles: Array[Node]

var _wait: float = 0.0
var _alphas: Dictionary = {}
var _glows: PackedVector2Array = PackedVector2Array()


## 플레이어의 층: 그림자는 바닥, 무기와 스킬 이펙트는 다른 몸보다 위(내 공격이 적에 가려지지 않게).
func layer_player() -> void:
	(player.get_node("Visual/Shadow") as CanvasItem).z_index = GROUND_Z
	(player.get_node("WeaponPivot") as CanvasItem).z_index = 1
	(player.get_node("SkillEffects") as CanvasItem).z_index = 1
	# 바닥 재질은 판 사이에 공유될 수 있어 앞 판의 불빛을 지운다.
	floor_material.set_shader_parameter("glow_count", 0)


func _process(delta: float) -> void:
	floor_material.set_shader_parameter("player_light", player.global_position)
	_wait -= delta
	if _wait <= 0.0:
		_wait = check_interval
		_check_hidden()
		_update_glows()
	# 형을 안 쓴다: 방이 바뀌며 지워진 노드를 형 있는 변수로 받으면 엔진 오류가 난다.
	for node in _alphas:
		if is_instance_valid(node):
			var item: CanvasItem = node as CanvasItem
			item.self_modulate.a = move_toward(item.self_modulate.a, _alphas[node], fade_speed * delta)


func _check_hidden() -> void:
	_alphas.clear()
	var points: Array[Vector2] = [player.global_position]
	for child in pool.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and not enemy.is_dead():
			points.append(enemy.global_position)
	for node in obstacles:
		if node is Pillar or node is TreeObstacle:
			_alphas[node] = hidden_alpha if points.any(node.hides) else 1.0


func _update_glows() -> void:
	var now: PackedVector2Array = PackedVector2Array()
	for i in terrain.centers.size():
		if terrain.kinds[i].glows and now.size() < MAX_GLOWS:
			now.append(terrain.centers[i])
	if now == _glows:
		return
	_glows = now
	floor_material.set_shader_parameter("glows", now)
	floor_material.set_shader_parameter("glow_count", now.size())
