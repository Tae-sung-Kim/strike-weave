class_name ComboCounter
extends RefCounted
# 순수 로직: 콤보 보너스 타격 연속 수(HIT 수). chain_time 안에 다음 보너스 타격이 없으면 끊긴다. 시간은 밖에서 넣는다.

var chain_time: float = 3.0
var _count: int = 0
var _last: float = -INF


func _init(chain: float = 3.0) -> void:
	chain_time = chain


## 보너스 타격 하나. 이어진 뒤의 수를 돌려준다.
func hit(now: float) -> int:
	_count = _count + 1 if now - _last <= chain_time else 1
	_last = now
	return _count


## now 기준 지금 수(끊겼으면 0).
func count(now: float) -> int:
	return _count if now - _last <= chain_time else 0


func reset() -> void:
	_count = 0
	_last = -INF
