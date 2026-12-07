class_name WaveData
extends Resource
# 웨이브 정의. 클리어: entries의 적을 모두 잡으면 끝. 시간 제한이 먼저 끝나면 남은 적을 둔 채 다음 웨이브가 온다.

@export var entries: Array[WaveEntry] = []
## 한 마리씩 나오는 간격(초).
@export var spawn_interval: float = 0.8
## 동시에 살아 있을 수 있는 최대 수. 꽉 차면 한 마리가 죽을 때까지 기다린다.
@export var max_alive: int = 12
## 시간 제한(초). 0이면 없음. 마지막 웨이브는 시간이 끝나도 다 잡을 때까지 계속된다.
@export var time_limit: float = 0.0
@export var is_boss_wave: bool = false
## 보스 웨이브에서 보스 대신 나올 수 있는 다른 보스들(도전 단계의 alt_boss_chance 확률로 하나).
@export var boss_alternatives: Array[EnemyData] = []
