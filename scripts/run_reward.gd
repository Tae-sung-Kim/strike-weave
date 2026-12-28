class_name RunReward
extends RefCounted
# 순수 함수: 판이 끝날 때 받는 재화.


## 처치 수 × reward_per_kill + 클리어한 웨이브 × reward_per_wave(× wave_scale, 무한 모드는 낮게) + 승리 보너스.
static func reward(kills: int, cleared_waves: int, victory: bool, run: RunData, wave_scale: float = 1.0) -> int:
	var total: int = maxi(0, kills) * run.reward_per_kill + roundi(maxi(0, cleared_waves) * run.reward_per_wave * wave_scale)
	if victory:
		total += run.victory_bonus
	return total


## 판 보상 전체: 기본 보상 + extra(높은 단계 추가분, stage_extra의 합), 거기에 시련·모드 배율.
static func total(kills: int, cleared: int, victory: bool, run: RunData, mode: GameMode, tier: DifficultyData, tier_index: int = 0, extra: float = 0.0) -> int:
	var base: float = reward(kills, cleared, victory, run, mode.loot_scale) + extra
	return roundi(base * mode.reward_scale_for(tier_index, tier) * mode.reward_scale)


## stage단계에서 번 amount에 더해지는 몫(단계마다 reward_per_stage씩, 1단계는 0).
static func stage_extra(amount: float, stage: int, spec: StageSpec) -> float:
	return amount * spec.reward_per_stage * maxi(0, stage - 1) if spec != null else 0.0
