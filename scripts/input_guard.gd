class_name InputGuard
extends RefCounted
# 순수 함수: 선택 화면이 열린 직후 연타로 잘못 고르는 것을 막는다. 시각은 실제 시간(ms)이라 게임이 멈춰도 흐른다.


## 열린 지 delay_sec이 지났으면 true(입력을 받는다).
static func is_open_for_input(opened_msec: int, now_msec: int, delay_sec: float) -> bool:
	return now_msec - opened_msec >= int(delay_sec * 1000.0)
