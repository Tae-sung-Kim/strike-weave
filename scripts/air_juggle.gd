class_name AirJuggle
extends RefCounted
# 순수 로직: 공중에 뜬 적을 다시 띄울 때의 체공 시간. 다시 띄울수록 짧아지고, 첫 띄움부터 총 체공 한도를 넘기면 더 못 띄운다(무한 저글링 방지).


## 이번에 줄 체공 시간(초). 0이면 더 띄울 수 없다.
## base = 효과 기본 시간, relaunches = 이미 다시 띄운 횟수, elapsed = 첫 띄움 뒤 공중에 있던 시간.
static func next_duration(base: float, relaunches: int, elapsed: float, decay: float, min_duration: float, max_total: float) -> float:
	var remaining: float = max_total - elapsed
	if remaining <= 0.0:
		return 0.0
	var d: float = maxf(base * pow(decay, relaunches), min_duration)
	return minf(d, remaining)
