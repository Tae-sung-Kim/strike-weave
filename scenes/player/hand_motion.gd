class_name HandMotion
extends Node
# 책임: 무기를 쥔 손(WeaponPivot/Hand)의 움직임만: 휘두르기, 찌르기, 들어 올리기, 막기 자세, 평소 자세. SkillEffects가 부른다.
# 평소 각도·위치는 WeaponVisual.apply_shape가 무기마다 hand의 meta(rest_angle, rest_x)로 정한다.

## 칼을 쥔 손(WeaponPivot의 자식). Player 씬에서 연결한다.
@export var hand: Node2D
## 평소 칼 각도(조준 방향 기준, 도). 옆으로 내려 든 자세.
@export var rest_angle_deg: float = 70.0
## 휘두를 때 칼이 도는 반각(도). 칠 때마다 방향이 바뀐다.
@export var swing_deg: float = 80.0
## 평소 손(칼 쥔 곳)의 위치: 몸 가장자리. 회전은 몸 중심을 도니 칼이 얼굴 위가 아니라 몸 옆에서 나온다.
@export var rest_position: Vector2 = Vector2(4.0, 0.0)
## 센 공격 선딜 젖힘 각도(도).
@export var windup_back_deg: float = 25.0
@export var thrust_back: float = 4.0
@export var thrust_reach: float = 9.0
## 내려찍기 들어 올린 각도(도, 머리 위 뒤쪽).
@export var raise_angle_deg: float = -130.0
## 막기 자세 각도(도, 앞을 가로막음).
@export var guard_angle_deg: float = -90.0
## 모션이 끝나고 평소 자세로 돌아가는 시간.
@export var return_time: float = 0.12

var _tween: Tween


## side(1 / -1) 방향으로 휘두른다. swing_time 동안 돌고 hold_time 뒤 평소 자세로.
func swing(side: float, swing_time: float, hold_time: float, windup: float = 0.0) -> void:
	var arc: float = deg_to_rad(swing_deg) * side
	_turn(-arc, arc, swing_time, hold_time, windup)


## 한 바퀴 돈다(회전 베기).
func spin(swing_time: float, hold_time: float) -> void:
	_turn(0.0, TAU, swing_time, hold_time)


## 찌르기: 칼을 조준 방향으로 두고 뒤로 당겼다가 앞으로 쭉.
func thrust(swing_time: float, hold_time: float) -> void:
	_kill()
	hand.rotation = 0.0
	hand.position = _rest_pos()
	_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(hand, "position:x", _rest_pos().x - thrust_back, swing_time / 2.0).set_ease(Tween.EASE_IN)
	_tween.tween_property(hand, "position:x", _rest_pos().x + thrust_reach, swing_time / 2.0).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(hold_time)
	_tween.tween_callback(to_rest)


## 머리 위로 들어 올린다(내려찍기 준비).
func raise(time: float) -> void:
	_kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(hand, "rotation", deg_to_rad(raise_angle_deg), time)


## 들어 올린 곳에서 앞으로 내리친 뒤 평소 자세로.
func lower() -> void:
	_turn(hand.rotation, 0.0, return_time, return_time)


## 막기 자세.
func guard() -> void:
	_kill()
	_tween = create_tween()
	_tween.tween_property(hand, "rotation", deg_to_rad(guard_angle_deg), return_time)


## 평소 자세로 부드럽게 돌아간다.
func to_rest() -> void:
	_kill()
	# 회전 베기 뒤(TAU)에 거꾸로 한 바퀴 되감지 않게 -PI~PI로 맞춘다.
	hand.rotation = wrapf(hand.rotation, -PI, PI)
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(hand, "rotation", _rest_angle(), return_time)
	_tween.parallel().tween_property(hand, "position", Vector2.ZERO, return_time)


## 바로 평소 자세(시작·취소).
func rest() -> void:
	_kill()
	hand.rotation = _rest_angle()
	hand.position = _rest_pos()


func _turn(from: float, to: float, swing_time: float, hold_time: float, windup: float = 0.0) -> void:
	_kill()
	hand.position = _rest_pos()
	hand.rotation = from
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if windup > 0.0:
		# 선딜 젖힘: 휘두르는 반대쪽으로 잠깐 더 당겼다가 휘두른다.
		hand.rotation = from - signf(to - from) * deg_to_rad(windup_back_deg)
		_tween.tween_property(hand, "rotation", from, windup)
	_tween.tween_property(hand, "rotation", to, swing_time)
	_tween.tween_interval(hold_time)
	_tween.tween_callback(to_rest)


func _rest_angle() -> float:
	return deg_to_rad(float(hand.get_meta(&"rest_angle", rest_angle_deg)))


func _rest_pos() -> Vector2:
	return Vector2(float(hand.get_meta(&"rest_x", rest_position.x)), 0.0)


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
