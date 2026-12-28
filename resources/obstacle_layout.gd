class_name ObstacleLayout
extends Resource
# 맵 장애물 배치. 기둥(돌)과 나무 두 종류. 모두 몸·투사체·근접 공격을 막는다. 세게 밀리거나 돌진하다 박은 적은 다친다(EnemySlam).
# 나무만 그림자가 있고, 그 안에 서면 회복할 수 있다(MapHazards).

## 기둥 반지름(px). 작을수록 적이 걸리지 않고 돌아간다.
@export var radius: float = 12.0
## 기둥 가운데 이만큼은 금이 가 있어 적이 박으면 부서진다.
@export var cracked_count: int = 2
## 나무 줄기 반지름(px).
@export var tree_radius: float = 10.0
## 나무 그림자: 나무 중심에서 이만큼 떨어진 곳(px)을 중심으로 반지름 shadow_radius인 원.
@export var shadow_offset: Vector2 = Vector2(14, 10)
@export var shadow_radius: float = 22.0

@export_group("Patterns")
## 손으로 만든 배치들. 웨이브마다 하나를 뽑아 뒤집어 쓴다. 비우면 장애물 없음.
@export var patterns: Array[ObstaclePattern] = []
## 플레이어가 선 자리에서 이만큼(px) 안의 기둥·나무는 놓지 않는다.
@export var player_clear: float = 45.0
## 물 지역이 아닌 방에도 물 지형 하나가 더 나올 확률(바닥 반응 재료).
@export_range(0.0, 1.0) var water_chance: float = 0.35
## 놓을 수 있는 영역(아레나 좌표). 위·아래는 HUD에 안 가리게 띄운다(아래는 스킬 칸 위 277까지 나무 그림자·지형 반지름이 닿지 않게 235까지).
@export var area: Rect2 = Rect2(50, 72, 540, 163)
