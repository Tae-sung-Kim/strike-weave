class_name WeaponData
extends Resource
# 무기 정의. 종류 구분은 처음부터 두되 지금은 기본값 하나만 쓴다.

enum WeaponType { DEFAULT }

@export var id: StringName
@export var display_name: String
@export var weapon_type: WeaponType = WeaponType.DEFAULT
@export var base_damage: int = 0

@export_group("Upgrade")
## 판 밖 영구 강화. 지금 단계는 세이브(SaveManager)에 있다. 대미지 = base_damage + 단계 × damage_per_level.
@export var max_level: int = 5
@export var damage_per_level: int = 2
## upgrade_costs[n] = n단계 → n+1단계 비용.
@export var upgrade_costs: PackedInt32Array = PackedInt32Array()
## 이 무기의 평타. 무기 종류마다 평타가 다르다.
@export var basic_attack: SkillData
