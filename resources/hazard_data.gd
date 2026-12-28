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
@export var count_max: int = 1
@export var min_gap: float = 70.0
@export_group("Slam")
## 적이 기둥·나무·벽에 이 속도(px/s) 이상으로 부딪히면 박은 것으로 친다(밀려서든 돌진해서든).
@export var slam_min_speed: float = 90.0
## 박은 적이 입는 추가 대미지(최대 체력 비율), 기절(초), 돌진하다 박았을 때 기절(초), 같은 적이 다시 박히기까지(초).
@export_range(0.0, 1.0) var slam_hp_ratio: float = 0.08
@export var slam_stun: float = 0.6
@export var dash_slam_stun: float = 1.2
## 짧으면 벽에 몰아 평타만 쳐도 적이 계속 기절한다(기절 + 공격 예고보다 길게).
@export var slam_cooldown: float = 3.0
@export_group("Tree Shade")
## 나무 그림자에 처음 들어가면 최대 체력의 이 비율을 한 번 회복한다(나무마다 1회, 쓰면 잎이 시든다).
@export_range(0.0, 1.0) var tree_heal_ratio: float = 0.1
