class_name ObstacleLayout
extends Resource
# 맵 장애물 배치: 기둥들의 위치(아레나 좌표)와 크기. 플레이어·적 몸과 적 투사체는 막고, 플레이어 투사체는 통과한다.

@export var positions: Array[Vector2] = []
## 기둥 반지름(px). 작을수록 적이 걸리지 않고 돌아간다.
@export var radius: float = 12.0
