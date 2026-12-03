class_name RunData
extends Resource
# 한 판 정의: 웨이브 순서와 웨이브 사이 쉬는 시간.

@export var waves: Array[WaveData] = []
## shortcut: 선택 화면이 생기기 전까지 웨이브 사이는 이 시간만큼 쉬고 바로 다음 웨이브.
@export var wave_break_time: float = 3.0
