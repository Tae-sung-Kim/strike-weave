class_name WeaponData
extends Resource
# 무기 정의. 종류 구분은 처음부터 두되 지금은 기본값 하나만 쓴다.

enum WeaponType { DEFAULT, STAFF, BOW, BATTLE_MAGE, SNIPER, SCEPTER }
## 합성 무기의 재료(부모) 무기 종류(마검=검, 석궁=활, 홀=지팡이). 무기 합성·표시에만 쓴다(스킬은 무기마다 따로). shortcut: 코드 상수, 합성 무기가 늘면 WeaponData 필드로 옮길 것.
const FUSED_PARENTS: Dictionary = {WeaponType.BATTLE_MAGE: [WeaponType.DEFAULT], WeaponType.SNIPER: [WeaponType.BOW], WeaponType.SCEPTER: [WeaponType.STAFF]}
## 회피 종류: 구르기(조준 방향), 뒷걸음(조준 반대로 물러남), 순간이동(아주 빠르게 조준 방향으로 이동, 벽에서 멈춤).
enum DodgeKind { ROLL, BACKSTEP, BLINK }

@export var id: StringName
@export var display_name: String
@export var weapon_type: WeaponType = WeaponType.DEFAULT
@export var base_damage: int = 0
## 판 밖에서 재화로 사는 값(0 = 처음부터 가짐).
@export var unlock_cost: int = 0
@export_group("Stats")
## 무기별 능력치 배율(검 = 1). 이동 속도, 평타 속도(평타 모션 시간만 나눔), 대미지.
@export var move_speed_scale: float = 1.0
@export var attack_speed_scale: float = 1.0
@export var damage_scale: float = 1.0
@export_group("Dodge")
@export var dodge_kind: DodgeKind = DodgeKind.ROLL
@export var dodge_speed: float = 360.0
@export var dodge_time: float = 0.18
@export var dodge_cooldown: float = 1.6
## 회피 시작부터 무적 시간(초).
@export var dodge_invuln_time: float = 0.2
@export_group("Trait")
## 무기 소개 한 줄, 고유 특성 이름·설명(번역 키). 설명의 %s는 태그 이름, %d는 보너스 %.
@export var description: String = ""
@export var trait_name: String = ""
@export var trait_description: String = ""
## 고유 특성: 이 태그를 가진 스킬 대미지에 trait_bonus(0.1 = +10%)를 더한다. 평타는 태그가 없어 영향 없음.
@export var trait_tags: Array[StringName] = []
@export var trait_bonus: float = 0.0
## 집중(지팡이): 같은 적을 이어 맞힐 때마다 대미지 +focus_per_hit, 최대 +focus_max. focus_reset_time초 안에 못 맞히거나 다른 적을 맞히면 처음부터. 0이면 꺼짐. 평타도 적용.
@export var focus_per_hit: float = 0.0
@export var focus_max: float = 0.0
@export var focus_reset_time: float = 2.0
## 강화 단계 보너스(같은 번호끼리 한 항목): 요구 단계, 종류(chain_time 초·move·attack_speed·trait·focus_max 비율), 값. WeaponBonus.total이 합친다.
@export var bonus_levels: PackedInt32Array = PackedInt32Array()
@export var bonus_kinds: Array[StringName] = []
@export var bonus_values: PackedFloat32Array = PackedFloat32Array()
@export_group("")
## 손에 든 모양(비우면 씬의 기본 칼). 색은 blade_color.
## 손(쥐는 곳)의 위치: 몸 중심에서 몸 가장자리까지 떨어진 거리(hand_x)와 그 손 기준 쥔 손 그림 위치(grip_x). 활처럼 칼날이 멀리서 시작하는 무기는 줄여서 몸 가까이 둔다.
@export var hand_x: float = 4.0
## 칼날·장식 도형을 뒤로(−x) 옮기는 거리. 활처럼 도형이 멀리서 시작하는 무기를 손 가까이로 당긴다(손은 몸 가장자리 그대로).
@export var shape_shift_x: float = 0.0
## 평소 자세에서 무기를 든 각도(도, 조준 방향 기준). 활처럼 앞으로 겨누는 무기는 작게.
@export var rest_angle_deg: float = 70.0
@export var grip_x: float = 3.4
@export var blade_polygon: PackedVector2Array = PackedVector2Array()
@export var blade_color: Color = Color(0.75, 0.75, 0.8)
## 장식(손잡이·가드·활시위·보석 등): 칼날 위에 겹쳐 그리는 도형들과 각각의 색(accent_colors[i]가 accent_polygons[i]). 칼날(blade_polygon)만 강화 단계 색·빛을 받는다.
@export var accent_polygons: Array[PackedVector2Array] = []
@export var accent_colors: PackedColorArray = PackedColorArray()
## 장착했을 때 캐릭터가 입는 옷(계열별 3벌, 합성 무기는 계열 옷 + 포인트 장식). 비우면 기본 옷.
@export var outfit: OutfitData

## 저장된 스킬 장착이 없는 무기(막 산 무기)가 판을 시작할 때 쓰는 스킬. 판 안에서만 쓰고 저장하지 않는다.
@export var start_skills: Array[SkillData] = []

@export_group("Upgrade")
## 판 밖 영구 강화(실패·하락 있음). 지금 단계는 세이브(SaveManager)에 있다. 대미지 = base_damage + 단계 × damage_per_level.
@export var max_level: int = 15
@export var damage_per_level: int = 2
## upgrade_costs[n] = n단계 → n+1단계 비용.
@export var upgrade_costs: PackedInt32Array = PackedInt32Array()
## success_rates[n] = n단계 → n+1단계 성공 확률(0~1). 모자라면 1(항상 성공).
@export var success_rates: PackedFloat32Array = PackedFloat32Array()
## 이 단계 이상에서 실패하면 한 단계 떨어진다(그 아래는 재화만 잃는다). 0강 초기화(파괴)는 없다.
@export var drop_from_level: int = 99
## 적 체력·공격력 = 원래 값 × (지금 대미지 ÷ 0강 대미지). 강화해도 난이도는 제자리(GDD 적 강함 비례).
@export var enemies_scale_with_level: bool = true
## 순서 콤보를 맞혔을 때 나머지 스킬 쿨타임을 줄이는 비율. 0 = ComboTable.bonus_cooldown_ratio 그대로. 순서가 끝없이 도는 무기는 낮춘다.
@export_range(0.0, 1.0) var combo_cooldown_ratio: float = 0.0
## 이 무기의 평타. 무기 종류마다 평타가 다르다.
@export var basic_attack: SkillData


func cooldown_ratio(table: ComboTable) -> float:
	return combo_cooldown_ratio if combo_cooldown_ratio > 0.0 else table.bonus_cooldown_ratio


## 스킬 태그에 맞는 고유 특성 배율(맞는 태그가 하나라도 있으면 1 + trait_bonus).
func trait_multiplier(tags: Array[StringName], extra: float = 0.0) -> float:
	for tag in tags:
		if trait_tags.has(tag):
			return 1.0 + trait_bonus + extra
	return 1.0


## 이 종류가 쓸 수 있는 스킬 종류들: 자기 종류뿐(합성 무기도 부모 무기 스킬을 같이 쓰지 않는다).
static func skill_types(type: WeaponType) -> Array:
	return [type]


## 보이는 이름(번역). 합성 무기는 앞에 ★.
func name_text() -> String:
	return (SkillData.FUSED_MARK if FUSED_PARENTS.has(weapon_type) else "") + tr(display_name)
