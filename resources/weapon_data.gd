class_name WeaponData
extends Resource
# 무기 정의. 종류 구분은 처음부터 두되 지금은 기본값 하나만 쓴다.

enum WeaponType { DEFAULT, STAFF, BOW }

@export var id: StringName
@export var display_name: String
@export var weapon_type: WeaponType = WeaponType.DEFAULT
@export var base_damage: int = 0
## 판 밖에서 재화로 사는 값(0 = 처음부터 가짐).
@export var unlock_cost: int = 0
## 스킬 대미지 배율: 근접 스킬, 원거리 스킬에 곱한다(평타 포함). 무기마다 강한 쪽이 다르다.
@export var melee_scale: float = 1.0
@export var ranged_scale: float = 1.0
## 손에 든 모양(비우면 씬의 기본 칼). 색은 blade_color.
@export var blade_polygon: PackedVector2Array = PackedVector2Array()
@export var blade_color: Color = Color(0.75, 0.75, 0.8)

@export_group("Upgrade")
## 판 밖 영구 강화(실패·하락 있음). 지금 단계는 세이브(SaveManager)에 있다. 대미지 = base_damage + 단계 × damage_per_level.
@export var max_level: int = 10
@export var damage_per_level: int = 2
## upgrade_costs[n] = n단계 → n+1단계 비용.
@export var upgrade_costs: PackedInt32Array = PackedInt32Array()
## success_rates[n] = n단계 → n+1단계 성공 확률(0~1). 모자라면 1(항상 성공).
@export var success_rates: PackedFloat32Array = PackedFloat32Array()
## 이 단계 이상에서 실패하면 한 단계 떨어진다(그 아래는 재화만 잃는다). 0강 초기화(파괴)는 없다.
@export var drop_from_level: int = 6
## 적 체력·공격력 = 원래 값 × (지금 대미지 ÷ 0강 대미지). 강화해도 난이도는 제자리(GDD 적 강함 비례).
@export var enemies_scale_with_level: bool = true
## 이 무기의 평타. 무기 종류마다 평타가 다르다.
@export var basic_attack: SkillData


## 스킬 종류에 맞는 대미지 배율.
func damage_scale(range_type: SkillData.RangeType) -> float:
	return ranged_scale if range_type == SkillData.RangeType.RANGED else melee_scale
