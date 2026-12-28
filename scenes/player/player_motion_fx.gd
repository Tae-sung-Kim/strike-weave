class_name PlayerMotionFx
extends Node2D
# 책임: 내 움직임 연출만(판정 없음). 회피·돌진·강한 타격 잔상, 달릴 때 발밑 먼지, 공격 때 몸이 조준 쪽으로 살짝 나갔다 돌아옴과 자세(BodyPose).
# Player가 매 프레임·입력 때 부른다. 잔상은 미리 만들어 둔 Visual 복사본을 돌려 쓴다.

## 내 겉모습(잔상으로 복사)과 몸(공격 때 앞으로). Player 씬에서 연결한다.
@export var visual: Node2D
@export var body: Node2D
## 먼지를 꺼낼 이펙트 풀은 Arena가 SkillCaster에 넣어 준 것을 쓴다.
@export var caster: SkillCaster

@export_group("Dodge Afterimage")
@export var ghost_count: int = 4
## 회피 중 잔상을 남기는 간격(초), 사라지는 시간(초), 색(투명도 포함).
@export var ghost_interval: float = 0.045
@export var ghost_fade: float = 0.25
@export var ghost_color: Color = Color(0.55, 0.8, 1.0, 0.55)
## 강한 타격 때 몸에서 커지며 사라지는 잔상의 크기와 투명도(색은 스킬 색). 돌진 잔상도 이 투명도를 쓴다.
@export var strike_ghost_scale: float = 1.45
@export var strike_ghost_alpha: float = 0.45
## 회피 방향 표시(몸 앞쪽 꺾쇠 화살표): 개수, 간격(px), 크기(px), 사라지는 시간(초), 색.
@export var arrow_count: int = 3
@export var arrow_gap: float = 7.0
@export var arrow_size: float = 4.0
@export var arrow_fade: float = 0.3
@export var arrow_color: Color = Color(1.0, 1.0, 1.0, 0.9)

@export_group("Run Dust")
@export var dust_scene: PackedScene
## 걷는 동안 먼지 간격(초)과 발밑 위치(px).
@export var dust_interval: float = 0.22
@export var dust_offset: Vector2 = Vector2(0, 8)

@export_group("Attack Lunge")
## 공격할 때 몸이 조준 쪽으로 나가는 거리(px)와 나갔다 돌아오는 시간(초).
@export var lunge_distance: float = 2.5
@export var lunge_time: float = 0.12
## 공격 자세의 기울기·늘어남 세기(1 = 기본, 0 = 끔).
@export var pose_lean: float = 1.0
@export var pose_stretch: float = 1.0

## 잔상에 모양을 그대로 옮길 움직이는 부위(Visual 기준).
const MOVING_PARTS: Array[String] = ["Body", "Body/Back", "Body/ScarfTail"]

var _ghosts: Array[Node2D] = []
## 움직이는 부위 원본들과, 잔상마다 같은 순서의 복사본들.
var _parts: Array[Node2D] = []
var _ghost_parts: Array[Array] = []
var _ghost_tweens: Array[Tween] = []
var _next_ghost: int = 0
var _ghost_left: float = 0.0
var _arrow_dir: Vector2 = Vector2.ZERO
var _arrow_alpha: float = 0.0
var _arrow_tween: Tween
var _dust_left: float = 0.0
var _lunge: Tween
var _body_rest: Vector2
var _pose: BodyPose
var _strike_color: Color = Color.WHITE


func _ready() -> void:
	_body_rest = body.position
	_pose = BodyPose.new(body)


## 지금 겉모습으로 잔상을 만든다. 외형·무기 옷을 다 입힌 뒤 Player가 부른다(먼저 만들면 잔상이 기본 모습으로 남는다).
func build_ghosts() -> void:
	for old in _ghosts:
		old.queue_free()
	_ghosts.clear()
	_ghost_parts.clear()
	_parts = _find_parts(visual)
	_ghost_tweens.clear()
	_next_ghost = 0
	for i in ghost_count:
		var ghost: Node2D = visual.duplicate() as Node2D
		ghost.top_level = true
		# top_level은 부모의 층을 물려받지 않는다. 캐릭터 층(z 1)과 같게.
		ghost.z_index = 1
		ghost.process_mode = Node.PROCESS_MODE_DISABLED
		ghost.visible = false
		# 몸 번쩍임 재질을 공유하지 않게(피격 번쩍임이 잔상까지 번지지 않게).
		var ghost_body: CanvasItem = ghost.get_node_or_null("Body") as CanvasItem
		if ghost_body != null:
			ghost_body.material = null
		var shadow: Node = ghost.get_node_or_null("Shadow")
		if shadow != null:
			shadow.queue_free()
		# 빛 조각까지 복사되면 잔상마다 따로 떠오른다.
		for motes in ghost.find_children("*", "CPUParticles2D", true, false):
			motes.free()
		add_child(ghost)
		_ghosts.append(ghost)
		_ghost_parts.append(_find_parts(ghost))
		_ghost_tweens.append(null)


## 회피 시작: 바로 첫 잔상, 가는 방향(dir)으로 꺾쇠 화살표가 잠깐 떠서 어느 쪽으로 가는지 보여 준다(뒷걸음 등).
func start_dodge(dir: Vector2 = Vector2.ZERO) -> void:
	_pose.stop()
	_ghost_left = 0.0
	_arrow_dir = dir
	if _arrow_tween != null and _arrow_tween.is_valid():
		_arrow_tween.kill()
	_arrow_alpha = 1.0 if dir != Vector2.ZERO else 0.0
	_arrow_tween = create_tween()
	_arrow_tween.tween_method(_set_arrow_alpha, 1.0, 0.0, arrow_fade)
	queue_redraw()


func _set_arrow_alpha(value: float) -> void:
	_arrow_alpha = value
	queue_redraw()


func _draw() -> void:
	if _arrow_alpha <= 0.0 or _arrow_dir == Vector2.ZERO:
		return
	var side: Vector2 = _arrow_dir.orthogonal()
	for k in arrow_count:
		var tip: Vector2 = _arrow_dir * (12.0 + k * arrow_gap)
		var a: float = _arrow_alpha * (1.0 - 0.25 * k)
		draw_polyline(PackedVector2Array([tip - _arrow_dir * arrow_size + side * arrow_size, tip, tip - _arrow_dir * arrow_size - side * arrow_size]), Color(arrow_color, arrow_color.a * a), 1.5)


## 회피 중 매 프레임.
func dodge_tick(delta: float) -> void:
	if _ghost_due(delta):
		_spawn_ghost(ghost_color)


## 돌진 스킬 중 매 프레임: 스킬 색 잔상("스킬 연출 줄이기"면 없음).
func dash_tick(delta: float) -> void:
	if _ghost_due(delta) and not SaveManager.get_setting("less_skill_fx"):
		_spawn_ghost(_strike_color)


## 공격·스킬 하나의 몸 연출: 자세, 강한 타격이면 커지며 사라지는 잔상. time = 모션 길이(초).
func strike(skill: SkillData, aim: float, time: float) -> void:
	_pose.lean = pose_lean
	_pose.stretch = pose_stretch
	_pose.play(skill, aim, time)
	_strike_color = Color(skill.color(), strike_ghost_alpha)
	if (skill.hit_strength != SkillData.HitStrength.LIGHT or caster.boost.heavy) and not SaveManager.get_setting("less_skill_fx"):
		_spawn_ghost(_strike_color, strike_ghost_scale)


func stop_pose() -> void:
	_pose.stop()


func _find_parts(root: Node2D) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for path in MOVING_PARTS:
		if root.has_node(path):
			found.append(root.get_node(path) as Node2D)
	return found


func _ghost_due(delta: float) -> bool:
	_ghost_left -= delta
	if _ghost_left > 0.0:
		return false
	_ghost_left = ghost_interval
	return true


## 지금 모습 그대로 잔상 하나. grow = 사라질 때의 크기(1 = 그대로).
func _spawn_ghost(color: Color, grow: float = 1.0) -> void:
	if _ghosts.is_empty():
		return
	var i: int = _next_ghost
	_next_ghost = (_next_ghost + 1) % _ghosts.size()
	var ghost: Node2D = _ghosts[i]
	if _ghost_tweens[i] != null and _ghost_tweens[i].is_valid():
		_ghost_tweens[i].kill()
	ghost.global_transform = visual.global_transform
	# 자세와 망토가 끌린 모양도 그대로 남긴다.
	for k in _parts.size():
		(_ghost_parts[i][k] as Node2D).transform = _parts[k].transform
	ghost.modulate = color
	ghost.visible = true
	var t: Tween = create_tween()
	t.tween_property(ghost, "modulate:a", 0.0, ghost_fade)
	if grow != 1.0:
		t.parallel().tween_property(ghost, "scale", ghost.scale * grow, ghost_fade)
	t.tween_callback(ghost.hide)
	_ghost_tweens[i] = t


## 걷기 중 매 프레임(moving = 실제로 움직이는 중).
func run_tick(delta: float, moving: bool) -> void:
	if not moving:
		_dust_left = 0.0
		return
	_dust_left -= delta
	if _dust_left > 0.0:
		return
	_dust_left = dust_interval
	if dust_scene != null and caster.effect_pool != null:
		caster.effect_pool.play(dust_scene, global_position + dust_offset, Vector2.ZERO, Color.WHITE)


## 공격·스킬을 쓸 때 몸이 aim 쪽으로 살짝 나갔다 돌아온다. distance가 0 이상이면 그 거리(스킬별), 아니면 기본값.
func lunge(aim: float, distance: float = -1.0) -> void:
	if _lunge != null and _lunge.is_valid():
		_lunge.kill()
	var out: Vector2 = _body_rest + Vector2.from_angle(aim) * (lunge_distance if distance < 0.0 else distance)
	_lunge = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lunge.tween_property(body, "position", out, lunge_time * 0.4)
	_lunge.tween_property(body, "position", _body_rest, lunge_time * 0.6).set_ease(Tween.EASE_IN)


## 도약 등 몸을 따로 움직일 때 나가기를 끊고 제자리로.
func stop_lunge() -> void:
	if _lunge != null and _lunge.is_valid():
		_lunge.kill()
		body.position = _body_rest
