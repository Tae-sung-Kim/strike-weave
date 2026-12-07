class_name ReactionRule
extends Resource
# 속성 반응 한 줄: 적에게 status_tag 상태가 있을 때 element_tag 공격이 맞으면 터진다(예: 화상 + 물 = 증기 폭발).
# 순서 콤보(ComboRule)와 달리 상태를 지우거나 주변에 대미지·상태를 퍼뜨린다. 밸런스는 combo_table.tres만 고친다.

@export var display_name: String
## 적에게 걸린 상태 태그(StatusEffect.tag, 예: 화상)와 맞힌 공격 태그(예: 물).
@export var status_tag: StringName
@export var element_tag: StringName
## 이번 타격 배율(콤보 배율에 곱한다). 1 = 그대로.
@export var multiplier: float = 1.0
## 반응 뒤 그 상태를 지운다(녹임·증발).
@export var consume_status: bool = false
## 맞은 적 주변 반지름(px). 0 = 퍼지지 않음. 맞은 적 자신은 빼고 주변 적에게만.
@export var radius: float = 0.0
## 주변 적이 받는 대미지 = 이번 타격 대미지 × 이 비율(콤보 배율 없음). 0 = 대미지 없음.
@export var splash_ratio: float = 0.0
## 주변 적에게 거는 상태(감전 등). 비우면 없음.
@export var splash_status: StatusEffect
## 반응 자리 이펙트, 주변 적마다 이펙트(EffectPool). 비우면 없음.
@export var effect_scene: PackedScene
@export var target_effect: PackedScene
## 반응 이름 글자 색.
@export var color: Color = Color(1, 1, 1)
