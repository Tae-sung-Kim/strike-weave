class_name ObstacleLayout
extends Resource
# 맵 장애물 배치. 기둥(돌)과 나무 두 종류. 모두 몸·투사체·근접 공격을 막는다. 세게 밀리거나 돌진하다 박은 적은 다친다(EnemySlam).
# 나무만 그림자가 있어서, 그림자 안에 있으면 맞는 공격이 빗나갈 수 있다.

## 기둥 위치(아레나 좌표)와 반지름(px). 작을수록 적이 걸리지 않고 돌아간다.
@export var positions: Array[Vector2] = []
@export var radius: float = 12.0
## 기둥 가운데 이만큼은 금이 가 있어 적이 박으면 부서진다.
@export var cracked_count: int = 2
## 나무 위치와 줄기 반지름(px).
@export var tree_positions: Array[Vector2] = []
@export var tree_radius: float = 10.0
## 나무 그림자: 나무 중심에서 이만큼 떨어진 곳(px)을 중심으로 반지름 shadow_radius인 원. 그 안에서 맞는 공격이 shadow_miss_chance 확률로 빗나간다. 기본 0(꺼짐): 그림자 밑에서만 싸우게 되는 것을 막음.
@export var shadow_offset: Vector2 = Vector2(14, 10)
@export var shadow_radius: float = 22.0
@export_range(0.0, 1.0) var shadow_miss_chance: float = 0.0

@export_group("Patterns")
## 손으로 만든 배치들. 있으면 웨이브마다 하나를 뽑아 뒤집어 쓴다. 비우면 아래 무작위 배치.
@export var patterns: Array[ObstaclePattern] = []
## 플레이어가 선 자리에서 이만큼(px) 안의 기둥·나무는 놓지 않는다.
@export var player_clear: float = 45.0
## 물 지역이 아닌 방에도 물 지형 하나가 더 나올 확률(바닥 반응 재료).
@export_range(0.0, 1.0) var water_chance: float = 0.35

@export_group("Random Placement")
## true면 판마다 무작위로 놓는다(위 positions·tree_positions는 쓰지 않음). false면 위 고정 위치.
@export var randomize_positions: bool = true
## 개수는 웨이브마다 (기본값 ~ max) 사이에서 무작위로 뽑는다(max가 기본값보다 작으면 고정).
@export var pillar_count: int = 4
@export var pillar_count_max: int = 6
@export var tree_count: int = 1
@export var tree_count_max: int = 1
## 놓을 수 있는 영역(아레나 좌표). 위·아래는 HUD에 안 가리게 띄운다(아래는 스킬 칸 위 277까지 나무 그림자·지형 반지름이 닿지 않게 235까지).
@export var area: Rect2 = Rect2(50, 72, 540, 163)
## 이 중심에서 이만큼(px) 안은 비운다(플레이어 시작 자리).
@export var center: Vector2 = Vector2(320, 180)
@export var center_clear: float = 70.0
## 장애물끼리 중심 간격(px).
@export var min_gap: float = 70.0
