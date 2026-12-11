class_name EnemyAnimator
extends Node
# 책임: 적 코드 애니메이션(피격 번쩍임·흔들림·찌그러짐, 걷기 통통, 사망 축소). Visual 아래만 움직인다.
# Enemy가 부른다. 풀에서 다시 쓸 때 reset()으로 처음 상태.

@export var visual: Node2D
## 번쩍임 셰이더(hit_flash)가 붙은 몸. 걷기 통통도 이 몸을 움직인다(그림자는 바닥).
@export var body: CanvasItem

@export_group("Hit Feedback")
@export var shake_strength: float = 2.0
@export var shake_time: float = 0.12
@export var death_time: float = 0.15

@export_group("Walk Bob")
## 이동 중 몸이 통통 튀는 높이(px)와 빠르기.
@export var walk_bob_height: float = 1.5
@export var walk_bob_speed: float = 14.0

var _visual_tween: Tween
var _flash_tween: Tween
var _bob_t: float = 0.0
## 데이터 장식(EnemyData.accent_*) 노드 풀. 풀로 돌아가거나 다시 쓸 때 숨기거나 새 값을 넣는다.
var _accents: Array[Polygon2D] = []


func reset(visual_scale: float, tint: Color) -> void:
	_kill(_visual_tween)
	_kill(_flash_tween)
	visual.position = Vector2.ZERO
	visual.rotation = 0.0
	visual.scale = Vector2.ONE * visual_scale
	visual.modulate = tint
	(body as Node2D).position = Vector2.ZERO
	_bob_t = 0.0
	_set_flash(0.0)


func flash() -> void:
	_kill(_flash_tween)
	_set_flash(1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, Feel.config.hit_flash_duration)


## 떨림(position)과 찌그러짐(scale)을 한 Tween에서 동시에.
func shake(visual_scale: float, hit_dir: Vector2 = Vector2.ZERO) -> void:
	_kill(_visual_tween)
	visual.scale = HitReaction.squash_scale(hit_dir, Feel.config.squash_amount) * visual_scale
	_visual_tween = create_tween().set_parallel(true)
	var step: float = shake_time / 3.0
	_visual_tween.tween_property(visual, "position", Vector2(shake_strength, 0.0), step)
	_visual_tween.tween_property(visual, "position", Vector2(-shake_strength, 0.0), step).from(Vector2(shake_strength, 0.0)).set_delay(step)
	_visual_tween.tween_property(visual, "position", Vector2.ZERO, step).from(Vector2(-shake_strength, 0.0)).set_delay(step * 2.0)
	_visual_tween.tween_property(visual, "scale", Vector2.ONE * visual_scale, Feel.config.squash_duration).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## 줄어들어 사라진 뒤 finished를 부른다(풀 반환).
func die(finished: Callable) -> void:
	_kill(_visual_tween)
	_visual_tween = create_tween()
	_visual_tween.tween_property(visual, "scale", Vector2.ZERO, death_time)
	_visual_tween.tween_callback(finished)


func walk_bob(delta: float, move: Vector2) -> void:
	var b: Node2D = body as Node2D
	if move == Vector2.ZERO:
		_bob_t = 0.0
		b.position.y = move_toward(b.position.y, 0.0, walk_bob_height * delta * 10.0)
		return
	_bob_t += delta * walk_bob_speed
	b.position.y = -absf(sin(_bob_t)) * walk_bob_height


func _set_flash(value: float) -> void:
	(body.material as ShaderMaterial).set_shader_parameter("flash_amount", value)


func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


## 데이터 장식을 입힌다(없으면 모두 숨김). 노드는 모자란 만큼만 만들어 다시 쓰고, 눈(Eyes) 아래에 두어 눈이 가려지지 않게 한다.
func set_accents(polygons: Array[PackedVector2Array], colors: PackedColorArray) -> void:
	var host: Node2D = body as Node2D
	var eyes: Node = host.get_node_or_null("Eyes")
	while _accents.size() < polygons.size():
		var accent: Polygon2D = Polygon2D.new()
		accent.use_parent_material = true
		host.add_child(accent)
		_accents.append(accent)
	for i in _accents.size():
		_accents[i].visible = i < polygons.size()
		if i < polygons.size():
			if eyes != null:
				host.move_child(_accents[i], eyes.get_index())
			_accents[i].polygon = polygons[i]
			_accents[i].color = colors[i] if i < colors.size() else Color.WHITE
