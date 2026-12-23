class_name AccessoryAffix
extends Resource
# 장신구 추가 옵션 하나의 종류. 얻거나 조합할 때 이 범위(value_min~value_max) 안에서 값이 랜덤으로 정해진다.

## 올리는 능력치(AccessoryBonus의 종류 이름). ELEMENT_DAMAGE면 element 속성 스킬의 대미지.
@export var stat: StringName = &"damage"
## stat이 element_damage일 때의 속성 id(fire 등). 아니면 비운다.
@export var element: StringName = &""
@export var value_min: float = 0.01
@export var value_max: float = 0.05
## 옵션을 뽑을 때의 비중(1 = 보통, 낮을수록 드물다).
@export var weight: float = 1.0
