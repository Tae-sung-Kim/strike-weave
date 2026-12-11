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
## 비어 있지 않으면 attack 대신 이 공격들을 차례로 쓴다(보스 패턴).
@export var attack_cycle: Array[EnemyAttack] = []
## 넉백을 덜 받는 정도(0 = 그대로, 1 = 안 밀림).
@export_range(0.0, 1.0) var knockback_resist: float = 0.0
## true면 쫓아올 때 물웅덩이를 돌아서 간다(근접형만 켠다. 돌진·원거리·보스는 끈다).
@export var avoids_hazards: bool = false

@export_group("Visual")
## Visual 노드 modulate. 회색 박스 도형에도 바로 적용된다.
@export var tint: Color = Color.WHITE
## palette_swap.gdshader의 target_1~4. 비어 있으면 셰이더를 쓰지 않는다.
@export var palette_colors: PackedColorArray = PackedColorArray()
## Visual 노드 scale 배율. 엘리트/보스는 키워서 만든다.
@export var visual_scale: float = 1.0
@export var is_elite: bool = false

@export_group("Boss")
## true면 HUD 보스 체력 바에 체력을 알린다.
@export var is_boss: bool = false
## 체력 비율이 이 값들 이하로 내려갈 때마다 다음 단계(빨라짐).
@export var phase_thresholds: PackedFloat32Array = PackedFloat32Array()
## 단계마다 이동·공격 속도 (1 + 이 값)배.
@export var phase_speed_step: float = 0.25
## 단계 n(1부터)에 들어가면 phase_attacks[n-1]을 공격 돌림에 더한다. 비우거나 null이면 빨라지기만 한다.
@export var phase_attacks: Array[EnemyAttack] = []
## 속성(불, 물, 번개 등). 비어 있으면 무속성. 색은 tint로 맞춘다.
@export var element: StringName = &""
## 몸에 덧붙이는 장식(가시, 불꽃 갈기, 바위 등) 도형과 색(같은 순서). 색은 Visual 색(tint)이 곱해지므로 밝은 회색·흰색 계열로 쓴다. 장식 개수는 종류당 2~4개로.
@export var accent_polygons: Array[PackedVector2Array] = []
@export var accent_colors: PackedColorArray = PackedColorArray()
## 죽을 때 아이템(스킬·룬)을 떨어뜨릴 확률 0~1. 엘리트는 1, 보스는 0(마지막 웨이브).
@export_range(0.0, 1.0) var drop_chance: float = 0.03
## 죽을 때 부르는 부하(분열형: kind SUMMON 공격 데이터를 그대로 쓴다. summon_enemy·summon_count·summon_radius). 없으면 그냥 죽는다.
@export var death_summon: EnemyAttack
@export_group("Shield")
## 앞쪽 방패 범위(도). 0 = 방패 없음. 앞에서 맞으면 대미지 × shield_damage_scale.
@export var shield_arc_deg: float = 0.0
@export_range(0.0, 1.0) var shield_damage_scale: float = 0.2
## 방패가 몸을 따라 도는 속도(도/초). 느릴수록 회피로 뒤를 잡기 쉽다. 0 = 즉시 돌아본다.
@export var shield_turn_speed: float = 0.0
## 이 태그 스킬 중 하나에 맞으면 방패가 깨진다(그 판 동안, 풀에서 다시 꺼내면 복구).
@export var shield_break_tags: Array[StringName] = [&"smash", &"breaker"]
@export_group("")
## 죽을 때 소리(Sfx id).
@export var death_sfx: StringName = &"enemy_die"
