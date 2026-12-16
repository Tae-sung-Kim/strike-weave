class_name PlayerShock
extends RefCounted
# 책임: 번개 지형 감전 상태. 주기마다 잠깐 경직(left > 0)하고, 그동안 몸 색을 노랗게 깜빡이게 하는 색을 돌려준다.

const TINT: Color = Color(1.0, 1.0, 0.1)
const TINT_DIM: Color = Color(1.0, 0.85, 0.4)

## 남은 감전 시간(초). 0이면 정상.
var left: float = 0.0
var _timer: float = -1.0


func is_shocked() -> bool:
	return left > 0.0


## 번개 지형(zone, 없거나 회피 중이면 null) 위에서 주기마다 감전한다.
func update(delta: float, zone: TerrainData) -> void:
	if zone == null:
		_timer = -1.0
		return
	if _timer < 0.0:
		_timer = zone.shock_interval
	_timer -= delta
	if _timer <= 0.0:
		_timer = zone.shock_interval
		left = zone.shock_time


## 감전 중이면 깜빡이는 노란색, 아니면 흰색(알파는 회피 연출이 쓰므로 alpha로 넘겨 받는다).
func tint(alpha: float) -> Color:
	var c: Color = Color.WHITE
	if left > 0.0:
		c = TINT if int(left * 20.0) % 2 == 0 else TINT_DIM
	return Color(c.r, c.g, c.b, alpha)


func tick(delta: float) -> void:
	if left > 0.0:
		left -= delta
