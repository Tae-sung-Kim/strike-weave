class_name StageTheme
extends Resource
# 테마 단계: 몇 단계마다 기본 구성을 대신하는 한 가지 적으로 몰린 구성(돌격 떼, 사수 둥지 등).

@export var id: StringName
## 번역 키(알림 글자용).
@export var display_name: String
## 이 단계부터 나올 수 있다.
@export var min_stage: int = 1
@export var entries: Array[WaveEntry] = []
