class_name QuestList
extends Resource
# 의뢰 목록과 내는 규칙.

@export var items: Array[QuestData] = []
## 한 번에 보여 주는 수.
@export var offer_count: int = 3
## 이 단계까지 깨 본 뒤부터 의뢰가 나온다(첫 판은 조작 익히기에 집중).
@export var unlock_stage: int = 1
## 보스 의뢰는 시작 단계에서 보스까지 이 단계 수 이하일 때만 낸다.
@export var boss_within: int = 3
## 재화 보상 의뢰가 주는 재화.
@export var currency_reward: int = 100


func find(id: StringName) -> QuestData:
	for q in items:
		if q.id == id:
			return q
	return null
