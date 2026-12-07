class_name FusionRecipe
extends Resource
# 스킬 조합 규칙 하나: 태그 tag_a를 가진 스킬 + 태그 tag_b를 가진 스킬(순서 무관) → result 스킬 영구 해금. 재료는 그대로, 재화만 든다(비용 = result.unlock_cost).

@export var tag_a: StringName
@export var tag_b: StringName
@export var result: SkillData
## 조합 성공 확률(0~1). 지금은 항상 성공(1), 나중에 데이터만 낮춘다. 실패하면 재화만 잃는다.
@export_range(0.0, 1.0) var success_rate: float = 1.0
