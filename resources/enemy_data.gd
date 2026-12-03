class_name EnemyData
extends Resource
# 적 정의. 수치는 여기(.tres)에서만 고친다.

@export var id: StringName
@export var display_name: String
@export var max_hp: int = 1
@export var move_speed: float = 0.0
@export var contact_damage: int = 0
## 잡으면 바로 들어오는 경험치.
@export var xp: int = 1
@export var scene: PackedScene
## 예고 후 공격. 없으면 쫓아오기만 한다.
@export var attack: EnemyAttack
## 넉백을 덜 받는 정도(0 = 그대로, 1 = 안 밀림).
@export_range(0.0, 1.0) var knockback_resist: float = 0.0

@export_group("Visual")
## Visual 노드 modulate. 회색 박스 도형에도 바로 적용된다.
@export var tint: Color = Color.WHITE
## palette_swap.gdshader의 target_1~4. 비어 있으면 셰이더를 쓰지 않는다.
@export var palette_colors: PackedColorArray = PackedColorArray()
## Visual 노드 scale 배율. 엘리트/보스는 키워서 만든다.
@export var visual_scale: float = 1.0
@export var is_elite: bool = false
## 속성(불, 물, 번개 등). 비어 있으면 무속성. 색은 tint로 맞춘다.
@export var element: StringName = &""
