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


## 판 보상 전체: 기본 보상 + (무한 모드) 깊이 보상 + (승리) 남은 시간 보너스, 거기에 도전 단계·모드 배율.
static func total(kills: int, cleared: int, victory: bool, run: RunData, mode: GameMode, tier: DifficultyData, time_left: float) -> int:
	var base: int = reward(kills, cleared, victory, run)
	if mode.endless:
		base += EndlessWave.depth_bonus(cleared, mode.endless_bonus_start, mode.endless_bonus_step)
	if victory:
		base += time_bonus(time_left, mode.time_bonus_per_second)
	return roundi(base * tier.reward_scale * mode.reward_scale)
