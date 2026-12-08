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
