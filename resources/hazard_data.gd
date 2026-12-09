class_name HazardData
extends Resource
# 맵 바닥 함정·이로운 지형 수치. 물웅덩이(들어가면 느려짐)와 나무 밑 1회 회복. 값은 data/hazards/*.tres에서 고친다.

@export_group("Puddle")
## 물웅덩이: 안에 있는 플레이어·적의 이동 속도가 이 비율만큼 줄어든다(0.4 = 40% 느려짐).
@export_range(0.0, 0.9) var slow: float = 0.4
@export var radius: float = 26.0
@export var color: Color = Color(0.16, 0.3, 0.34, 0.55)
## 불이익 표시 색(테두리 점선과 아래 화살표). 속성 지형(원 색 = 속성)과 구분하려고 붉은 계열.
@export var warn_color: Color = Color(0.95, 0.4, 0.3)
## 웨이브마다 이만큼(최소~최대) 무작위로 놓는다. 서로·장애물과 min_gap 이상 떨어진다.
@export var count_min: int = 1
@export var count_max: int = 2
@export var min_gap: float = 70.0
@export_group("Tree Shade")
## 나무 그림자에 처음 들어가면 최대 체력의 이 비율을 한 번 회복한다(나무마다 1회, 쓰면 잎이 시든다).
@export_range(0.0, 1.0) var tree_heal_ratio: float = 0.1
