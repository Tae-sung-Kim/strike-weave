class_name RunReward
extends RefCounted
# 순수 함수: 판이 끝날 때 받는 재화.


## 처치 수 × reward_per_kill + 클리어한 웨이브 × reward_per_wave + 승리 보너스.
static func reward(kills: int, cleared_waves: int, victory: bool, run: RunData) -> int:
	var total: int = maxi(0, kills) * run.reward_per_kill + maxi(0, cleared_waves) * run.reward_per_wave
	if victory:
		total += run.victory_bonus
	return total
