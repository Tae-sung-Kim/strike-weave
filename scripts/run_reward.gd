class_name RunReward
extends RefCounted
# 순수 함수: 판이 끝날 때 받는 재화.


## 처치 수 × reward_per_kill + 클리어한 웨이브 × reward_per_wave + 승리 보너스.
static func reward(kills: int, cleared_waves: int, victory: bool, run: RunData) -> int:
	var total: int = maxi(0, kills) * run.reward_per_kill + maxi(0, cleared_waves) * run.reward_per_wave
	if victory:
		total += run.victory_bonus
	return total


## 판 보상 전체: 기본 보상, 거기에 시련·모드 배율.
static func total(kills: int, cleared: int, victory: bool, run: RunData, mode: GameMode, tier: DifficultyData, tier_index: int = 0) -> int:
	var base: int = reward(kills, cleared, victory, run)
	return roundi(base * mode.reward_scale_for(tier_index, tier) * mode.reward_scale)
