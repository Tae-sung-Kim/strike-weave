class_name StageBand
extends Resource
# 단계 구간: from_stage 단계부터 다음 구간이 시작하기 전까지 쓰는 기본 적 구성.

@export var from_stage: int = 1
@export var entries: Array[WaveEntry] = []
## 이 구간의 테마 단계 마릿수에 더 곱하는 배율. 구간이 바뀌면 마릿수 증가가 1배부터 다시 시작해서, 깊은 구간의 테마가 시시해지지 않게 한다.
@export var theme_scale: float = 1.0
