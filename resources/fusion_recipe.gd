class_name FusionRecipe
extends Resource
# 스킬 조합 하나: a + b(순서 무관, id로 비교) → result. 정비 화면에서 두 스킬을 골라 만든다.

@export var a: SkillData
@export var b: SkillData
@export var result: SkillData
## 조합 성공 확률(0~1). 지금은 항상 성공(1), 나중에 데이터만 낮춘다. 실패하면 재화만 잃는다.
@export_range(0.0, 1.0) var success_rate: float = 1.0
