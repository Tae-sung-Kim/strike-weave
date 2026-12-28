class_name StageSpec
extends Resource
# 단계(스테이지) 구성표: 구간별 적 구성, 테마 단계, 보스 주기, 마릿수 증가, 강함 곡선, 첫 클리어 보너스. 수치는 모두 여기(.tres)에서 고친다.

## from_stage 오름차순. 단계 번호 이하 중 가장 늦은 구간이 쓰인다.
@export var bands: Array[StageBand] = []
@export var themes: Array[StageTheme] = []
## 몇 단계마다 테마 단계가 되나(보스 단계는 제외).
@export var theme_every: int = 4
## 몇 단계마다 보스 단계가 되나(0이면 없음). 보스 목록은 boss_source의 웨이브를 차례로 돌려 쓴다.
@export var boss_every: int = 10
@export var boss_source: GameMode

@export_group("Count")
## 구간이 시작한 뒤 단계가 하나 오를 때마다 마릿수에 더하는 비율, 최대 배율.
@export var count_growth: float = 0.06
@export var count_cap: float = 3.0
@export var spawn_interval: float = 0.6
@export var max_alive_base: int = 10
## 이 단계마다 동시 수 +1, 상한.
@export var max_alive_step: int = 3
@export var max_alive_cap: int = 30
## 단계(전투) 제한 시간 = 적 수 × spawn_interval(다 나오는 시간) + time_margin, 최대 time_limit초(0이면 제한 없음). time_margin이 0이면 time_limit 고정.
@export var time_limit: float = 120.0
@export var time_margin: float = 30.0

@export_group("Power")
## 적 강함 배율 = 1 + linear × (단계 - 1) + quad × (단계 - 1)². 무기 강화 단계와 상관없이 단계로만 정해진다.
@export var power_linear: float = 0.1
@export var power_quad: float = 0.003

@export_group("Reward")
## 처치·단계 보상이 단계마다 더 느는 비율(0.1 = 단계마다 +10%씩 더하기, 1단계는 그대로).
@export var reward_per_stage: float = 0.1
## 처음 클리어한 단계에 한 번만 주는 보너스 = base + per_stage × 단계.
@export var first_clear_base: int = 50
@export var first_clear_per_stage: int = 10
