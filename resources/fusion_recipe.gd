class_name FusionRecipe
extends Resource
# 스킬 조합 하나: a + b(순서 무관, id로 비교) → result. 정비 화면에서 두 스킬을 골라 만든다.

@export var a: SkillData
@export var b: SkillData
@export var result: SkillData
