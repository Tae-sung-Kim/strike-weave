class_name SkillData
extends Resource
# 스킬 정의. 근접/원거리 모두 같은 대미지 계산을 거친다.

enum RangeType { MELEE, RANGED }
## STRIKE = 앞 베기, DASH_STRIKE = 커서 쪽으로 미끄러진 뒤 베기, SPIN = 내 주변 한 바퀴, BLOCK = 앞 반원 막기(대미지 없음),
## SLAM = hit_delay 동안 들어 올린 뒤 앞쪽 hit_offset 지점에 반지름 area 원으로 내려찍기.
## LEAP = 돌진처럼 커서 쪽으로 dash_distance를 날아가며(몸은 jump_height만큼 포물선) 착지 때 내 주변 반지름 area 원을 친다.
enum Action { STRIKE, DASH_STRIKE, SPIN, BLOCK, SLAM, LEAP }
## 칼 모션. 회전·내려찍기·막기는 action으로 정해진다.
enum Motion { SWING, THRUST }

@export var id: StringName
@export var display_name: String
@export var icon: Texture2D
@export var range_type: RangeType = RangeType.MELEE
@export var action: Action = Action.STRIKE
@export var motion: Motion = Motion.SWING
## 콤보 규칙용 이름표. 여러 개 가능(불 베기 = 베기 + 불). 평타는 비워 둔다.
@export var tags: Array[StringName] = []
@export var damage_multiplier: float = 1.0
@export var area: float = 0.0
## 맞힐 때 거는 상태 효과(출혈·빙결 등).
@export var effects: Array[StatusEffect] = []
@export var effect_scene: PackedScene
## 공격 모션 시간(초). 모션 중에는 평타도 스킬도 받지 않는다.
@export var motion_time: float = 0.3
## 맞은 적을 밀어내는 초기 속도(px/s).
@export var knockback: float = 0.0
## 쿨타임(초). 쓴 순간부터 돈다. 평타는 0.
@export var cooldown: float = 0.0
## 예고 중인 적을 맞히면 그 적의 공격을 끊는다.
@export var interrupts: bool = false
## 판 밖 해금 비용(재화). 0 = 처음부터 레벨업 카드에 나온다.
@export var unlock_cost: int = 0
## 베기 이펙트 색.
@export var effect_color: Color = Color(1, 1, 1, 0.7)
## 베기·회전 부채꼴 재질(예: 불꽃 셰이더). 비우면 단색 effect_color. ShaderMaterial이면 쓸 때마다 radius(부채꼴 반지름) 파라미터를 넣어 준다.
@export var slash_material: Material
## 휘두를 때 부채꼴 호를 따라 뿌릴 파티클(CPUParticles2D 씬, 방향 있는 점 방출). 비우면 없음.
@export var swing_particles: PackedScene

@export_group("Slam")
## 들어 올리는 시간(초). 이 뒤에 맞는다. 회피로 끊긴다.
@export var hit_delay: float = 0.0
## 판정 원 중심까지 앞쪽 거리(px).
@export var hit_offset: float = 0.0

@export_group("Dash Strike / Leap")
@export var dash_distance: float = 0.0
@export var dash_time: float = 0.0
## 도약: 몸이 뜨는 높이(px)와 착지 때 터뜨릴 이펙트(먼지 등, EffectPool).
@export var jump_height: float = 0.0
@export var land_effect: PackedScene

@export_group("Block")
## 막는 시간(초). 이 동안 제자리에 선다.
@export var block_time: float = 0.0
## 막는 범위(도). 커서 방향 기준 앞쪽.
@export var block_arc_deg: float = 180.0

@export_group("Ranged Only")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 0.0
## 날아가는 거리(px). 수명 = 거리 ÷ 속도, 1초 이하(GDD).
@export var projectile_range: float = 0.0
## 맞은 자리 폭발 반지름(px). 0 = 폭발 없음(맞은 적만). 폭발이면 반지름 안의 적 모두 같은 대미지.
@export var explode_radius: float = 0.0
## 더 지나갈 수 있는 적 수. 0 = 처음 맞은 적에서 사라짐.
@export var pierce_count: int = 0

@export_group("Sound")
## 쓸 때 소리(Sfx id). 내려찍기는 내려칠 때. 비우면 소리 없음.
@export var cast_sfx: StringName = &"swing"
## 맞혔을 때 소리. 막기 스킬은 막아 냈을 때.
@export var hit_sfx: StringName = &"hit"
