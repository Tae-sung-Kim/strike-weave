class_name SkillData
extends Resource
# 스킬 정의. 근접/원거리 모두 같은 대미지 계산을 거친다.

enum RangeType { MELEE, RANGED }

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
@export var range_type: RangeType = RangeType.MELEE
@export var damage_multiplier: float = 1.0
@export var area: float = 0.0
@export var effects: Array[Resource] = []
@export var effect_scene: PackedScene

@export_group("Ranged Only")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 0.0
@export var pierce_count: int = 0
