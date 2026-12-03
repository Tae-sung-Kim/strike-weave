class_name ComboRule
extends Resource
# 순서 콤보 규칙 한 줄: from_tag 스킬에 맞은 적에게 to_tag 스킬이 이어 맞으면 multiplier.

@export var from_tag: StringName
@export var to_tag: StringName
@export var multiplier: float = 1.0
