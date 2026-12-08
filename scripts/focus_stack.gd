class_name FocusStack
extends RefCounted
# 순수 함수: 같은 적을 이어 맞힐수록 쌓이는 집중 보너스(지팡이). 다른 적을 맞히거나 오래 못 맞히면 처음부터.


## 이번 타격 전에 쌓여 있던 횟수. 같은 적이고 reset_time 안이면 이어 가고, 아니면 0.
static func stacks(count: int, same_target: bool, elapsed: float, reset_time: float) -> int:
	return count if same_target and elapsed <= reset_time else 0


## 쌓인 횟수 → 대미지 배율(1 + 횟수 × per_hit, 최대 1 + max_bonus).
static func multiplier(count: int, per_hit: float, max_bonus: float) -> float:
	return 1.0 + minf(count * per_hit, max_bonus)
