class_name ComboRule
extends Resource
# 순서 콤보 규칙 한 줄: from_tag 스킬에 맞은 적에게 to_tag 스킬이 이어 맞으면 multiplier.

@export var from_tag: StringName
@export var to_tag: StringName
@export var multiplier: float = 1.0
## 앞 스킬에 이 태그 중 하나라도 있으면 이 규칙은 안 쓴다(비슷한 규칙과 배율이 겹치지 않게).
@export var skip_from: Array[StringName] = []
