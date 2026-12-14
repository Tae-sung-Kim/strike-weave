class_name SkillOption
extends Resource
# 스킬 옵션 하나: 영구 스킬 강화가 RunData.option_unlock_level 이상이면 스킬 창에서 스킬당 하나 고른다(세이브 skill_options). 판 시작 때 스킬 복사본에 적용된다.
# 수치와 효과는 데이터라 .tres만 더하면 옵션이 늘어난다. 글자는 번역 키.

@export var id: StringName
## 이름(번역 키)과 설명(번역 키, 숫자 없이).
@export var display_name: String
@export var description: String
## 범위(area)에 더하는 비율(0.3 = +30%).
@export var area_bonus: float = 0.0
## 넉백에 더하는 비율.
@export var knockback_bonus: float = 0.0
## 관통 수에 더한다(원거리).
@export var pierce_bonus: int = 0
## 폭발 반지름에 더한다(px, 원거리). 0 → 양수면 폭발이 생긴다.
@export var explode_bonus: float = 0.0
## 맞힐 때 더 거는 상태 효과(출혈 등). 비우면 없음.
@export var effect: StatusEffect


## 복사본 스킬에 적용한다. 원본 .tres의 배열을 건드리지 않게 효과 목록은 복사해서 더한다.
func apply_to(skill: SkillData) -> void:
	skill.area *= 1.0 + area_bonus
	skill.knockback *= 1.0 + knockback_bonus
	skill.pierce_count += pierce_bonus
	skill.explode_radius += explode_bonus
	if effect != null:
		skill.effects = skill.effects.duplicate()
		skill.effects.append(effect)
