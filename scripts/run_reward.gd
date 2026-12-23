class_name RunReward
extends RefCounted
# 순수 함수: 판이 끝날 때 받는 재화.


## 처치 수 × reward_per_kill + 클리어한 웨이브 × reward_per_wave(× wave_scale, 무한 모드는 낮게) + 승리 보너스.
static func reward(kills: int, cleared_waves: int, victory: bool, run: RunData, wave_scale: float = 1.0) -> int:
	var total: int = maxi(0, kills) * run.reward_per_kill + roundi(maxi(0, cleared_waves) * run.reward_per_wave * wave_scale)
	if victory:
		total += run.victory_bonus
	return total


## 판 보상 전체: 기본 보상, 거기에 시련·모드 배율.
static func total(kills: int, cleared: int, victory: bool, run: RunData, mode: GameMode, tier: DifficultyData, tier_index: int = 0) -> int:
	var base: int = reward(kills, cleared, victory, run, mode.loot_scale)
	return roundi(base * mode.reward_scale_for(tier_index, tier) * mode.reward_scale)
