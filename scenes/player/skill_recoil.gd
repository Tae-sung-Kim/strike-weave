class_name SkillRecoil
extends RefCounted
# 책임: 원거리 스킬을 쏘며 뒤로 물러나는 짧은 미끄러짐(후퇴 사격). SkillCaster가 start()하고 update마다 tick()한다.

var _left: float = 0.0
var _velocity: Vector2 = Vector2.ZERO


## 조준 반대 방향으로 distance를 time 동안 물러난다. distance나 time이 0 이하면 아무것도 안 한다.
func start(aim: float, distance: float, time: float) -> void:
	if distance <= 0.0 or time <= 0.0:
		return
	_left = time
	_velocity = -Vector2.from_angle(aim) * (distance / time)


## 이번 프레임 속도(끝났으면 ZERO).
func tick(delta: float) -> Vector2:
	if _left <= 0.0:
		return Vector2.ZERO
	_left -= delta
	return _velocity


func active() -> bool:
	return _left > 0.0


func cancel() -> void:
	_left = 0.0
