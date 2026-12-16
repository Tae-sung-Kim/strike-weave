class_name RoomZone
extends Resource
# 속성 지역 하나(불·물·번개). 방(웨이브)을 이 지역으로 고르면 그 방의 지형·바닥 색조가 정해진다. 문 선택 화면에 이름과 한 줄 힌트가 보인다.

## 지역 이름과 한 줄 힌트(번역 키).
@export var display_name: String = ""
@export var hint: String = ""
## 문 카드의 색 띠.
@export var color: Color = Color(1, 1, 1)
## 이 지역의 속성 지형 종류(개수는 Arena의 terrain_count_min~max, 판마다 1~2개).
@export var terrain: TerrainData
## 바닥(과 벽 일부)에 곱하는 색조(흰색 = 변화 없음).
@export var tint: Color = Color(1, 1, 1)
## 이 지역의 속성(적·룬 편중 기준). 비우면 편중 없음.
@export var element: StringName = &""
## 이 속성 룬이 드랍에서 나올 가중치(다른 룬은 1). 2 = 두 배.
@export var rune_weight: int = 2
## 웨이브의 다른 속성 적이 이 지역 속성 적으로 바뀔 확률(그 웨이브에 지역 속성 적이 있을 때만).
@export_range(0.0, 1.0) var enemy_swap_chance: float = 0.5
## 방 모양: 갈 수 있는 부분의 볼록 다각형(640×360 좌표, 시계 방향 아님). 비우면 기본 직사각형. 보스 방은 항상 직사각형.
@export var shape_points: PackedVector2Array = PackedVector2Array()
## 이 지역 속성과 같은 속성의 적(보스 제외)은 더 강하고 크다: 체력 배율과 크기 배율. 1 = 변화 없음.
@export_range(1.0, 3.0) var native_hp_scale: float = 1.25
@export_range(1.0, 2.0) var native_size_scale: float = 1.15
## 이 속성 지역의 보스가 돌림에 더하는 전용 공격(boss_variant가 복사본에만 넣는다). 비우면 없음.
@export var boss_attack: EnemyAttack
## boss_attack 말고도 더하는 전용 공격들(속성마다 다른 패턴).
@export var boss_attacks_extra: Array[EnemyAttack] = []
