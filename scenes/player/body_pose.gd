class_name BodyPose
extends RefCounted
# 책임: 공격할 때 몸(Body)의 자세. 조준 쪽으로 기울기(rotation)와 늘어남·눌림(scale)만 바꾼다.
# 위치는 PlayerMotionFx의 나가기와 도약이, Visual은 걷기·회피가 쓰므로 건드리지 않는다. 그림뿐이고 판정은 없다.

## 자세 하나 = 순서대로 [모션 시간 비율, 기울기(도, + = 조준 쪽), 늘어남(+ = 길쭉, - = 납작)]. 끝나면 원래 자세로 돌아온다.
const SWING: Array = [[0.12, -5.0, -0.08], [0.2, 9.0, 0.06], [0.3, 6.0, 0.0]]
const THRUST: Array = [[0.12, -7.0, -0.1], [0.15, 13.0, 0.1], [0.3, 9.0, 0.04]]
const DASH: Array = [[0.1, 6.0, -0.1], [0.5, 15.0, 0.08]]
const SLAM: Array = [[0.45, -8.0, 0.16], [0.12, 10.0, -0.2], [0.2, 6.0, -0.1]]
const LEAP: Array = [[0.15, 0.0, -0.18], [0.45, 5.0, 0.14], [0.3, 5.0, -0.16]]
const BLOCK: Array = [[0.15, -5.0, -0.1], [0.65, -5.0, -0.1]]
const SHOT: Array = [[0.12, 4.0, -0.05], [0.12, -9.0, 0.04], [0.3, -5.0, 0.0]]
const CAST: Array = [[0.25, -4.0, 0.12], [0.15, 6.0, -0.08]]
## 회전 베기: 몸 너비가 이 비율까지 좁아졌다 돌아오기를 되풀이해 도는 것처럼 보인다.
const SPIN_NARROW: float = 0.55
const SPIN_TURNS: int = 2

var body: Node2D
## 기울기와 늘어남 세기(PlayerMotionFx의 @export에서 받는다).
var lean: float = 1.0
var stretch: float = 1.0
var _tween: Tween


func _init(target: Node2D) -> void:
	body = target


static func keys_for(skill: SkillData) -> Array:
	match skill.action:
		SkillData.Action.DASH_STRIKE:
			return DASH
		SkillData.Action.SLAM:
			return SLAM
		SkillData.Action.LEAP:
			return LEAP
		SkillData.Action.BLOCK:
			return BLOCK
		SkillData.Action.RAIN:
			return CAST
	if skill.range_type == SkillData.RangeType.RANGED:
		return SHOT
	return THRUST if skill.motion == SkillData.Motion.THRUST else SWING


## time 동안 skill에 맞는 자세를 잡고 원래대로 돌아온다. 하던 자세는 끊고 지금 모습에서 이어 간다.
func play(skill: SkillData, aim: float, time: float) -> void:
	_kill()
	if time <= 0.0:
		_rest()
		return
	_tween = body.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if skill.action == SkillData.Action.SPIN:
		body.rotation = 0.0
		body.scale = Vector2.ONE
		for i in SPIN_TURNS:
			_tween.tween_property(body, "scale:x", SPIN_NARROW, time * 0.5 / SPIN_TURNS)
			_tween.tween_property(body, "scale:x", 1.0, time * 0.5 / SPIN_TURNS).set_ease(Tween.EASE_IN)
		return
	var used: float = 0.0
	# 위·아래를 볼 때는 기울기가 거의 없고 늘어남만 남는다.
	var side: float = cos(aim)
	for key: Array in keys_for(skill):
		used += key[0]
		_step(time * key[0], deg_to_rad(key[1]) * side * lean, Vector2(1.0 - key[2] * stretch, 1.0 + key[2] * stretch))
	_step(time * maxf(0.05, 1.0 - used), 0.0, Vector2.ONE)


## 회피·사망 등으로 자세를 끊고 바로 원래대로.
func stop() -> void:
	_kill()
	_rest()


func _step(time: float, angle: float, size: Vector2) -> void:
	_tween.tween_property(body, "rotation", angle, time)
	_tween.parallel().tween_property(body, "scale", size, time)


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _rest() -> void:
	body.rotation = 0.0
	body.scale = Vector2.ONE
