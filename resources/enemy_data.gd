class_name EnemyData
extends Resource
# 적 정의. 수치는 여기(.tres)에서만 고친다.

@export var id: StringName
@export var display_name: String
@export var max_hp: int = 1
@export var move_speed: float = 0.0
@export var contact_damage: int = 0
@export var scene: PackedScene
