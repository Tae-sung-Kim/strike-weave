class_name DifficultyData
extends Resource
# 도전 단계 하나. 단계 목록은 RunData.difficulties(순서 = 단계 번호, 0이 기본). 승리로 클리어하면 다음 단계가 열린다.

## 적 체력·대미지에 더하는 비율(0.25 = +25%). 무기 강화로 오르는 적 강함에 곱해진다.
@export var power_bonus: float = 0.0
## 판 보상(재화) 배율.
@export var reward_scale: float = 1.0
## 적이 아이템을 떨어뜨릴 확률 배율(최대 1로 자른다).
@export var drop_scale: float = 1.0
## 일반 웨이브의 적 수를 늘리는 비율(0.2 = +20%, 보스 웨이브는 그대로). 한 번에 나오는 최대 수는 그대로다.
@export var extra_enemy_ratio: float = 0.0
## 보스 웨이브에서 다른 보스(WaveData.boss_alternatives)가 나올 확률(0~1).
@export_range(0.0, 1.0) var alt_boss_chance: float = 0.0
