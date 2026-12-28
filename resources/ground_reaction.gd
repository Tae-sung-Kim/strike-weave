class_name GroundReaction
extends Resource
# 바닥 반응 한 줄: 이 지형(TerrainData.reactions)에 element_tag 스킬이 닿으면 지형이 change_time초 동안 바뀌고 위의 적에게 효과를 준다.
# 형을 Resource로 둔 칸은 데이터끼리 서로 가리키는 순환 참조를 피하려는 것이다(TerrainData.enemy_status와 같은 이유).

## 이름 글자(번역 키)와 색.
@export var display_name: String
@export var color: Color = Color.WHITE
## 닿은 스킬의 속성 태그.
@export var element_tag: StringName
## 바뀐 지형(TerrainData). 비우면 vanishes에 따라 사라지거나 그대로 쉰다.
@export var becomes: Resource
@export var vanishes: bool = false
## 바뀌어 있는(또는 다시 반응하지 않는) 시간(초). 지나면 원래 지형으로 돌아온다.
@export var change_time: float = 6.0
## 위에 있던 적이 받는 대미지 = 무기 대미지 × 이 비율(0 = 없음), 거는 상태(StatusEffect, 보스 제외).
@export var damage_ratio: float = 0.0
@export var enemy_status: Resource
## 지형 가운데 이펙트, 적마다 이펙트.
@export var effect_scene: PackedScene
@export var target_effect: PackedScene
