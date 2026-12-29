class_name StageTheme
extends Resource
# 테마 단계: 몇 단계마다 기본 구성을 대신하는 한 가지 적으로 몰린 구성(돌격 떼, 사수 둥지 등).

@export var id: StringName
## 이 단계부터 나올 수 있다.
@export var min_stage: int = 1
## 이 단계까지만 나온다(0 = 끝없음). 약한 테마를 깊은 단계에서 새 테마로 바꿔 끼울 때 쓴다.
@export var max_stage: int = 0
@export var entries: Array[WaveEntry] = []
