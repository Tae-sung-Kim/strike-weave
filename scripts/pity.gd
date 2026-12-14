class_name Pity
extends RefCounted
# 순수 함수: 연속 실패 보정(천장). 같은 대상에서 실패가 쌓일수록 다음 성공 확률에 더해 노가다를 막는다.


## 연속 실패 횟수(streak)만큼 step씩, 최대 cap까지의 성공 확률 보정.
static func bonus(streak: int, step: float, cap: float) -> float:
	return minf(maxi(streak, 0) * step, cap)


## 기본 확률 rate에 보정 bonus를 더한다. 100%(보정이 필요 없는 구간)는 그대로, 최대 1.
static func apply(rate: float, bonus_value: float) -> float:
	return rate if rate >= 1.0 else minf(1.0, rate + bonus_value)
