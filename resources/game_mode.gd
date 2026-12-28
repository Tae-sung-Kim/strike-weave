class_name GameMode
extends Resource
# 게임 모드: 일반 판과 다른 규칙만 담는다. waves가 비면 RunData의 웨이브(일반 모드)를 쓴다.

## 모드 이름(번역 키).
@export var display_name: String = "MODE_STAGE"
@export var waves: Array[WaveData] = []
## 웨이브 사이 회복 비율. 0보다 작으면 RunData 값.
@export var heal_ratio: float = -1.0
## 판 보상에 곱한다.
@export var reward_scale: float = 1.0
## false면 이 모드로는 도전 단계가 열리지 않는다(일반 모드 진행 보호).
@export var grants_tier: bool = true
## 결과 화면 본문 번역 키(인자: 클리어한 웨이브, 전체 웨이브, 보상, 보유 재화). 비면 기본 본문.
@export var result_format: String = ""
## true면 방을 클리어할 때마다 문 선택(다음 방의 속성 지역 고르기)을 연다. 고르면 쉬워져서 지금은 모든 모드에서 끔.
@export var door_choice: bool = false
## true면 문 선택 없이 방마다 속성 지역이 무작위로 바뀐다(문 선택이 꺼져 있을 때만 쓴다).
@export var random_zone: bool = false
## false면 맵에 속성 지형(버프·너프 장판)을 놓지 않는다(보스만 상대하는 모드용).
@export var map_terrain: bool = true
## 0보다 크면 난이도 단계마다 적 강함을 단계 × 이 값으로 정한다(0.1이면 기본 0%, 1단계 +10%, 2단계 +20%...). 0이면 난이도 데이터(DifficultyData.power_bonus)를 쓴다.
@export var tier_power_step: float = 0.0
## 0보다 크면 tier_power_step 대신 단계마다 곱해서 오른다: 강함 보너스 = (1 + 이 값)^단계 - 1(0.12면 각성 10 = +211%, 20 = +865%). 낮은 단계는 완만하고 높은 단계만 가파르다.
@export var tier_power_growth: float = 0.0
## 0보다 크면 단계마다 판 보상을 단계 × 이 값만큼 더한다(0.05면 각성 10 = ×1.5). 0이면 난이도 데이터(DifficultyData.reward_scale). 보스 수가 늘어도 보상이 크게 뛰지 않게 완만하게 둔다.
@export var tier_reward_step: float = 0.0
## 0보다 크면 이 모드만의 단계 수(0 = 기본, 그 위 = 각성 1~). 단계 진행은 모드별로 따로 저장되고, 판을 승리로 끝내면 다음 단계가 열린다. 0이면 RunData.difficulties를 단계 모드와 같이 쓴다.
@export var tier_count: int = 0
## 각성 보스 변종(AwakenBoss): 이 단계부터 보스 절반이, full_from 단계부터 모든 보스가 속성 변종(RunData.zones의 속성)으로 나온다. 0이면 끔.
@export var awaken_mixed_from: int = 0
@export var awaken_full_from: int = 0
## 10을 넘는 각성의 추가 규칙(0이면 끔). haste_from부터 보스가 빨라진다(이동 속도 +haste_ratio, 공격 준비·쉬는 시간 -haste_ratio).
@export var haste_from: int = 0
@export var haste_ratio: float = 0.2
## no_heal_from부터 웨이브 사이 회복이 없다.
@export var no_heal_from: int = 0
## boss_time_from부터 보스 웨이브마다 제한 시간(마지막 보스 제외). 넘기면 다음 보스가 합류한다.
@export var boss_time_from: int = 0
@export var boss_time_limit: float = 75.0
## true면 보스를 잡을 때 보스 전리품(AccessoryData.boss_trophy)을 trophy_run_chance(난이도 단계)로 굴린다. 일반 장신구 드롭은 없다.
@export var boss_trophies: bool = false
## 보스 전리품이 한 판(보스를 모두 잡았을 때) 동안 나올 확률 = 기본 + 난이도 단계 × 오름폭, 최대값에서 멈춘다(0.002 = 0.2%). 난이도가 끝없이 늘어도 최대값을 넘지 않는다.
@export var trophy_base_chance: float = 0.0
@export var trophy_step_chance: float = 0.0
@export var trophy_max_chance: float = 0.0
## 보스 전리품 스킬 조각이 한 판 동안 나올 확률(기본 + 단계 × 오름폭, 최대값에서 멈춤). 조각은 여러 개 모아야 해서 장신구보다 높게 둔다.
@export var shard_base_chance: float = 0.0
@export var shard_step_chance: float = 0.0
@export var shard_max_chance: float = 0.0
## 고유 속성 스킬 조각이 보스 한 마리에서 나올 확률(두 모드 모두). 못 나올 때마다 pity_step씩 올라 pity_cap까지 더한다(실패 보정, 나오면 처음으로).
@export var element_shard_chance: float = 0.0
@export var element_shard_pity_step: float = 0.0
@export var element_shard_pity_cap: float = 0.0


## 난이도 단계(tier)에서 보스 전리품 스킬 조각이 한 판 동안 나올 확률.
func shard_run_chance(tier: int) -> float:
	return minf(shard_max_chance, shard_base_chance + maxi(0, tier) * shard_step_chance) if boss_trophies else 0.0


## 난이도 단계(tier)에서 보스 전리품이 한 판 동안 나올 확률.
func trophy_run_chance(tier: int) -> float:
	return minf(trophy_max_chance, trophy_base_chance + maxi(0, tier) * trophy_step_chance) if boss_trophies else 0.0
## 결과 화면 제목(번역 키). 비면 승리·패배 제목. 값이 있으면 금색.
@export var end_text: String = ""

## 있으면 단계 모드: 고정 단계(StageGen)를 하나씩 깨며 죽을 때까지 이어진다. 단계 진행은 무기별로 저장된다.
@export var stage_spec: StageSpec
## 무한 모드: 단계 클리어 창 없이 이어지고, 보스 다음 단계가 시작 지점으로 열린다(진행은 EndlessProgress). 시련은 기본으로 고정.
@export var endless: bool = false
## true면 판 시작 전에 의뢰를 고를 수 있다(RunQuests).
@export var quests: bool = false
## 단계 보상과 아이템 드랍 확률에 곱한다(무한 모드는 단계 모드보다 낮게).
@export var loot_scale: float = 1.0
## 단계 모드에서 이 단계까지 클리어해야 열린다(0이면 처음부터).
@export var unlock_after_stage: int = 0
## 무한 모드에서 보스를 잡은 뒤 다음 단계까지 쉬는 시간(초).
@export var boss_break: float = 3.0


## 끝이 없는 모드인가(단계 모드).
## 난이도 단계(tier)에서 적 강함 보너스(0.25 = +25%).
func power_bonus(tier: int, data: DifficultyData) -> float:
	# data는 단계 모드 난이도 목록에서 가져온다. 각성처럼 목록보다 단계가 많으면 부르는 쪽이 마지막 것을 넘긴다.
	if tier_power_growth > 0.0:
		return pow(1.0 + tier_power_growth, tier) - 1.0
	return tier * tier_power_step if tier_power_step > 0.0 else data.power_bonus


## 난이도 단계(tier)의 판 보상 배율.
func reward_scale_for(tier: int, data: DifficultyData) -> float:
	return 1.0 + tier * tier_reward_step if tier_reward_step > 0.0 else data.reward_scale


## 규칙이 켜지는 단계(from > 0)에 도달했나.
static func rule_on(from: int, tier: int) -> bool:
	return from > 0 and tier >= from


func open_ended() -> bool:
	return stage_spec != null

## 리더보드(스팀 붙일 때 쓴다): 순위표 이름(""이면 순위 없음, 보스 러시는 뒤에 _각성 번호가 붙는다)과 말이 안 되는 기록을 거르는 최소 시간(한 단계·보스당 평균 초).
@export var leaderboard_id: String = ""
@export var leaderboard_min_seconds: float = 0.0
