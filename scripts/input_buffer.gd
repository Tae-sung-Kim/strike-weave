class_name InputBuffer
extends RefCounted
# 순수 로직: 눌렀지만 바로 못 쓴 입력을 window초 동안 기억한다. 시간은 밖에서 넣는다(실제 시간).

var _pressed_at: Dictionary = {}


func press(action: StringName, now: float) -> void:
	_pressed_at[action] = now


## window초 안에 누른 적이 있나(지우지 않는다).
func has_recent(action: StringName, now: float, window: float) -> bool:
	return _pressed_at.has(action) and now - _pressed_at[action] <= window


## 있으면 지우고 true. 한 번 누른 것은 한 번만 쓴다.
func consume(action: StringName, now: float, window: float) -> bool:
	if not has_recent(action, now, window):
		return false
	_pressed_at.erase(action)
	return true


func clear() -> void:
	_pressed_at.clear()
