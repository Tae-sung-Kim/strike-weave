class_name WeaponData
extends Resource
# 무기 정의. 종류 구분은 처음부터 두되 지금은 기본값 하나만 쓴다.

enum WeaponType { DEFAULT }

@export var id: StringName
@export var display_name: String
@export var weapon_type: WeaponType = WeaponType.DEFAULT
@export var base_damage: int = 0
@export var upgrade_level: int = 0
