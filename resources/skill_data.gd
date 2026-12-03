class_name SkillData
extends Resource
# 스킬 정의. 근접/원거리 모두 같은 대미지 계산을 거친다.

enum RangeType { MELEE, RANGED }

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
@export var range_type: RangeType = RangeType.MELEE
## 콤보 규칙용 이름표. 여러 개 가능(불 베기 = 베기 + 불). 평타는 비워 둔다.
@export var tags: Array[StringName] = []
@export var damage_multiplier: float = 1.0
@export var area: float = 0.0
@export var effects: Array[Resource] = []
@export var effect_scene: PackedScene
## 공격 모션 시간(초). 모션 중에는 평타도 스킬도 받지 않는다.
@export var motion_time: float = 0.3
## 맞은 적을 밀어내는 초기 속도(px/s).
@export var knockback: float = 0.0
## 쿨타임(초). 쓴 순간부터 돈다. 평타는 0.
@export var cooldown: float = 0.0
## 베기 이펙트 색.
@export var effect_color: Color = Color(1, 1, 1, 0.7)

@export_group("Ranged Only")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 0.0
@export var pierce_count: int = 0
