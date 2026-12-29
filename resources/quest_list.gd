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
## 재화 보상 = 난이도별 기본 + 최고 클리어 단계 × 단계당(쉬움, 보통 순서).
@export var currency_base: PackedInt32Array = [40, 80]
@export var currency_per_stage: PackedInt32Array = [2, 4]
## 어려운 의뢰는 이 단계까지 깨 본 뒤부터 나온다. 10단계 보스는 맞지 않고 잡기 쉬워(자동 플레이 16번 중 15번) 되풀이하면 룬이 쏟아지므로 그 위로 둔다.
@export var hard_unlock_stage: int = 20
## 어려운 의뢰는 최고 클리어 단계보다 이만큼 낮은 단계부터 센다(쉬운 단계 반복으로 룬을 얻지 못하게).
@export var hard_within: int = 5


func currency_for(quest: QuestData, best_stage: int) -> int:
	return currency_base[quest.level] + currency_per_stage[quest.level] * best_stage


## 이 의뢰를 세기 시작하는 단계(0 = 어디서나).
func from_stage(quest: QuestData, best_stage: int) -> int:
	return maxi(0, best_stage - hard_within) if quest.level == QuestData.Level.HARD else 0


func find(id: StringName) -> QuestData:
	for q in items:
		if q.id == id:
			return q
	return null
