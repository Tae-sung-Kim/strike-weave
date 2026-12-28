class_name ComboHint
extends Node2D
# 책임: 커서에 가장 가까운 적 하나를 골라, 지금 스킬마다 보너스·감소인지 Events.combo_hints_changed로 알리고(스킬 칸이 빛난다),
# 그 적 머리 위에 마지막에 맞은 스킬 색 고리를 그린다(이어 맞힐 수 있는 시간만큼 줄어든다). Arena가 만든다. 계산은 타격과 같은 SkillHit.combo_on.

## 다시 고르는 간격(초).
@export var interval: float = 0.1
## 커서에서 이보다 먼 적은 고르지 않는다(px).
@export var reach: float = 110.0
@export var ring_radius: float = 6.0
@export var ring_width: float = 2.0
## 적 원점에서 고리까지의 높이(px, 적 크기 배율을 곱함).
@export var ring_height: float = 20.0
@export var back_color: Color = Color(0, 0, 0, 0.55)

var player: Player
var pool: Node

var _target: Enemy
var _timer: float = 0.0
var _hints: PackedInt32Array = []


func _ready() -> void:
	# 캐릭터·이펙트 위, 처치 터짐(4) 아래.
	z_index = 3


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = interval
		refresh()
	queue_redraw()


func refresh() -> void:
	_target = nearest(player.caster.aim_point)
	var hints: PackedInt32Array = []
	for skill in player.skills:
		hints.append(_hint(skill))
	if hints != _hints:
		_hints = hints
		Events.combo_hints_changed.emit(hints)


func nearest(at: Vector2) -> Enemy:
	var best: Enemy = null
	var best_distance: float = reach * reach
	for node in pool.get_children():
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead():
			continue
		var distance: float = at.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _hint(skill: SkillData) -> int:
	# 막기는 때리는 스킬이 아니다.
	if skill == null or _target == null or skill.action == SkillData.Action.BLOCK or skill.combo_tags().is_empty():
		return 0
	var combo: Dictionary = player.caster.combo_on(_target, skill)
	# 금색은 쿨타임이 줄어드는 조건(순서 보너스)과 같게. 속성 상성만 유리한 것은 표시하지 않는다.
	if combo["good"]:
		return 1
	return -1 if combo["multiplier"] < 1.0 and not is_equal_approx(combo["multiplier"], 1.0) else 0


## 이어 맞힐 수 있는 시간이 남은 비율(0 = 끝남).
func time_ratio() -> float:
	if not is_instance_valid(_target) or not _target.is_inside_tree() or _target.is_dead():
		return 0.0
	var hold: float = player.combo_table.chain_time + player.caster.bonus_chain_time
	return clampf(1.0 - (RunManager.game_time() - _target.last_skill_time) / hold, 0.0, 1.0)


func _draw() -> void:
	var ratio: float = time_ratio()
	if ratio <= 0.0:
		return
	var center: Vector2 = to_local(_target.global_position) - Vector2(0, ring_height * _target.body_scale())
	draw_circle(center, ring_radius + ring_width, back_color)
	draw_arc(center, ring_radius, -PI / 2.0, -PI / 2.0 + TAU * ratio, 24, _target.last_skill_color, ring_width)
