class_name RunReward
extends RefCounted
# 순수 함수: 판이 끝날 때 받는 재화.


## 처치 수 × reward_per_kill + 클리어한 웨이브 × reward_per_wave + 승리 보너스.
static func reward(kills: int, cleared_waves: int, victory: bool, run: RunData) -> int:
	var total: int = maxi(0, kills) * run.reward_per_kill + maxi(0, cleared_waves) * run.reward_per_wave
	if victory:
		total += run.victory_bonus
	return total


## 남은 시간(초, 소수 버림) × 초당 보너스. 시간이 없거나 음수면 0.
static func time_bonus(time_left: float, per_second: int) -> int:
	return floori(maxf(0.0, time_left)) * maxi(0, per_second)
