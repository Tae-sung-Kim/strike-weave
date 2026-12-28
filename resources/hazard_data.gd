class_name HazardData
extends Resource
# 맵 장애물 수치. 기둥·벽 박기와 나무 밑 1회 회복. 값은 data/hazards/*.tres에서 고친다.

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
## 나무 그림자에 처음 들어가면 최대 체력의 이 비율을 한 번 회복한다(쓰면 잎이 시든다). 방 시작 때 min에서 tree_grow_time초 동안 max까지 자란다.
@export_range(0.0, 1.0) var tree_heal_min: float = 0.05
@export_range(0.0, 1.0) var tree_heal_max: float = 0.15
@export var tree_grow_time: float = 25.0
