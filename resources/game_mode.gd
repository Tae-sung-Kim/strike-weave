class_name GameMode
extends Resource
# 게임 모드: 일반 판과 다른 규칙만 담는다. waves가 비면 RunData의 웨이브(일반 모드)를 쓴다.

## 모드 이름(번역 키).
@export var display_name: String = "MODE_NORMAL"
@export var waves: Array[WaveData] = []
## 웨이브 사이 회복 비율. 0보다 작으면 RunData 값.
@export var heal_ratio: float = -1.0
## 판 보상에 곱한다.
@export var reward_scale: float = 1.0
## false면 이 모드로는 도전 단계가 열리지 않는다(일반 모드 진행 보호).
@export var grants_tier: bool = true
## 웨이브를 클리어할 때마다 레벨업 선택을 이만큼 준다(보스가 경험치를 안 줘서).
@export var level_ups_per_wave: int = 0
## 결과 화면 본문 번역 키(인자: 클리어한 웨이브, 전체 웨이브, 레벨, 보상, 보유 재화). 비면 기본 본문.
@export var result_format: String = ""
## 판 전체 제한 시간(초). 0이면 없음. 넘으면 패배.
@export var run_time_limit: float = 0.0
## 승리할 때 남은 시간 1초당 추가 보상(재화).
@export var time_bonus_per_second: int = 0
## false면 웨이브 시간 제한을 쓰지 않는다(웨이브는 적을 다 잡아야 끝남). 타임어택은 판 전체 시간만 쓴다.
@export var waves_have_time_limit: bool = true
## true면 방을 클리어할 때마다 문 선택(다음 방의 속성 지역 고르기)을 연다. 고르면 쉬워져서 지금은 모든 모드에서 끔.
@export var door_choice: bool = false
## true면 문 선택 없이 방마다 속성 지역이 무작위로 바뀐다(문 선택이 꺼져 있을 때만 쓴다).
@export var random_zone: bool = false
## 결과 화면 제목(번역 키). 비면 승리·패배 제목. 값이 있으면 금색.
@export var end_text: String = ""
## true면 일반 모드를 한 번 클리어해야 메인 화면에서 고를 수 있다.
@export var requires_clear: bool = false

## 있으면 단계 모드: 고정 단계(StageGen)를 하나씩 깨며 죽을 때까지 이어진다. 단계 진행은 무기별로 저장된다.
@export var stage_spec: StageSpec


## 끝이 없는 모드인가(무한 웨이브 또는 단계 모드).
func open_ended() -> bool:
	return endless or stage_spec != null


@export_group("Endless")
## true면 무한 웨이브: 죽을 때까지 계속. 일반 웨이브(보스 제외)를 순환하며 깊어질수록 늘고 강해진다.
@export var endless: bool = false
## 이 웨이브 수마다 보스 웨이브(endless_boss_source 모드의 웨이브를 차례로. 보스 러시 모드를 넣는다).
@export var endless_boss_every: int = 5
@export var endless_boss_source: GameMode
## 웨이브 하나 깊어질 때마다 적 수에 더하는 비율, 적 강함(체력·대미지)에 더하는 비율.
@export var endless_count_growth: float = 0.08
@export var endless_power_growth: float = 0.04
## 한 번에 나오는 최대 수의 상한(웨이브 3개마다 1씩 늘어난다).
@export var endless_max_alive_cap: int = 30
## 이 웨이브보다 깊이 클리어한 웨이브마다 (깊이 × step) 재화를 더 준다.
@export var endless_bonus_start: int = 6
@export var endless_bonus_step: int = 4
