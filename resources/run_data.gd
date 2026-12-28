class_name RunData
extends Resource
# 한 판 정의: 웨이브 순서, 웨이브 사이 흐름, 스킬·드랍 수치.

@export var waves: Array[WaveData] = []
## 웨이브 사이 쉬는 시간(초).
@export var wave_break_time: float = 0.15
## 웨이브 사이 회복량 = 최대 체력 × 이 비율.
@export var heal_ratio: float = 0.3
## 적이 세질 때 공격력이 따라 오르는 비율(1이면 체력과 똑같이, 0이면 안 오름).
@export_range(0.0, 1.0) var enemy_attack_growth: float = 0.2
## 단계에 따른 적 강함이 이 값을 넘으면 공격력은 더 오르지 않는다(체력은 계속 오른다). 내 체력은 거의 안 늘어서 깊은 단계에서 두세 대에 죽지 않게.
@export var enemy_attack_depth_cap: float = 4.0
## 공격 순서: 동시에 공격(예고 포함)할 수 있는 적의 몫 합(EnemyAttack.turn_cost). 보스는 따르지도 세지도 않는다.
@export var enemy_attack_limit: int = 5
## 다른 적이 공격을 시작한 뒤, 플레이어가 회피한 뒤 새 공격이 시작되지 않는 시간(초).
@export var enemy_attack_gap: float = 0.15
@export var enemy_attack_dodge_pause: float = 0.5

@export_group("Skills")
## 판 시작 때 칸에 넣는 스킬(앞 칸부터).
@export var start_skills: Array[SkillData] = []
## 드랍으로 나올 수 있는 스킬(해금된 것만).
@export var skill_pool: Array[SkillData] = []
## 보스 전리품 스킬(SkillData.trophy_shards > 0). 보스 러시 보스만 조각을 떨구고, 다 모으면 해금된다.
@export var trophy_skills: Array[SkillData] = []
## 고유 속성 스킬(element_locked, trophy_shards > 0, unlock_cost > 0). 단계 모드 보스와 보스 러시 보스가 조각을 떨구고, 조각을 다 모은 뒤 재화로 연다.
@export var element_skills: Array[SkillData] = []

@export_group("Drop")
## 떨어질 수 있는 속성 룬. 스킬은 skill_pool 중 해금된 것(둘 다 판이 끝나면 보관함으로).
@export var drop_runes: Array[ElementData] = []
## 드랍이 룬일 확률(나머지는 스킬. 줄 스킬이 없으면 룬).
@export_range(0.0, 1.0) var rune_drop_ratio: float = 0.6
## 장신구 목록(귀걸이·반지·팔찌). 떨어질 수 있는 전부.
@export var accessories: Array[AccessoryData] = []
## 드랍이 장신구일 확률(먼저 판정, 나머지는 룬·스킬 조각). 단계 보스의 장신구는 GameMode.boss_accessory_chance.
@export_range(0.0, 1.0) var accessory_drop_ratio: float = 0.08
## 약한 단계 반복 방지: 무기 특수 효과 단계(WeaponData.bonus_levels)를 하나 넘을 때마다 드랍이 온전히 나오는 가장 낮은 단계.
@export var loot_full_stages: PackedInt32Array = PackedInt32Array([3, 6, 10, 15, 22, 30, 40, 50])
## 그보다 낮은 단계의 드랍 확률 배율과, 몇 단계 차이까지 그 배율인가(더 낮으면 0).
@export_range(0.0, 1.0) var loot_low_scale: float = 0.3
## 단계별 장신구 수치 상한(범위 안 위치 0~1): stages[n]단계까지 caps[n], 그 뒤는 1.
@export var accessory_cap_stages: PackedInt32Array = PackedInt32Array([20, 40])
@export var accessory_caps: PackedFloat32Array = PackedFloat32Array([0.4, 0.7])
## 스킬 조합표(메인 스킬 창). 태그 규칙.
@export var fusions: Array[FusionRecipe] = []
## 룬 합성표(메인 스킬 창). 재료 룬은 보관함에서 소비된다.
@export var rune_fusions: Array[RuneRecipe] = []

@export_group("Permanent Skill Upgrade")
## 스킬 영구 강화 최대 단계.
@export var skill_max_level: int = 8
## 스킬 해금 가격이 이미 해금한 스킬 수마다 기본 비용의 이 비율만큼 오른다(0.1 = 한 개당 +10%, 0 = 고정).
@export var skill_unlock_step: float = 0.07
## 해금 가격 배율의 상한(기본 비용의 몇 배까지).
@export var skill_unlock_max_scale: float = 2.5
## 스킬 영구 강화가 이 단계 이상이면 옵션 칸이 하나씩 열린다(칸마다 옵션 하나, 같은 옵션을 두 칸에 못 쓴다).
@export var option_unlock_levels: PackedInt32Array = PackedInt32Array([4, 8])
## 스킬 영구 강화 성공 확률: rates[n] = n단계 → n+1단계. 모자라면 1(항상 성공). 실패하면 재화·조각만 잃는다.
@export var skill_upgrade_rates: PackedFloat32Array = PackedFloat32Array([1, 1, 1, 0.9, 0.8, 0.7, 0.6, 0.5])
## 연속 실패 보정(천장): 같은 대상에서 실패할 때마다 다음 성공 확률에 더하는 값과 그 최대치(무기·스킬 강화 공통).
@export_range(0.0, 0.2) var pity_step: float = 0.05
@export_range(0.0, 1.0) var pity_cap: float = 0.3
## 영구 단계 하나: 대미지 배율 × (1 + 이 값), 쿨타임 × (1 - 이 값).
@export var skill_damage_step: float = 0.1
@export var skill_cooldown_step: float = 0.05
## 다음 단계 비용: 재화 = base × (단계 + 1)², 조각 = 단계 + 1.
@export var skill_upgrade_cost_base: int = 50
@export_group("Skill Level Perks")
## 영구 단계에 닿으면 모든 스킬에 붙는 공통 효과(스킬에 맞는 것만). 범위: 3강 +15%. 5강: 투사체는 관통 +1, 그 밖은 넉백 +30%. 8강: 센 타격 + 범위 +10%.
@export var perk_area_level: int = 3
@export var perk_area_bonus: float = 0.15
@export var perk_reach_level: int = 5
@export var perk_pierce: int = 1
@export var perk_knockback_bonus: float = 0.3
@export var perk_finisher_level: int = 8
@export var perk_finisher_area: float = 0.1

@export_group("Weapons")
## 고를 수 있는 무기(첫 번째 = 기본 무기, 처음부터 가짐).
@export var weapons: Array[WeaponData] = []
## 캐릭터 외형 선택지(능력 차이 없음, 첫 항목이 기본).
@export var looks: Array[LookData] = []
## 무기 해금 값: n번째로 사는 무기의 값(무기 종류와 상관없음, 검은 처음부터 가짐). 길이를 넘으면 마지막 값.
@export var weapon_unlock_costs: PackedInt32Array = PackedInt32Array([500, 1000])
## 무기 합성 레시피(결과 무기는 weapons에도 있어야 카드로 보인다).
@export var weapon_recipes: Array[WeaponRecipe] = []

@export_group("Difficulty")
## 도전 단계 목록(순서 = 단계 번호, 0이 기본).
@export var difficulties: Array[DifficultyData] = []

@export_group("Rooms")
## 방마다 무작위로 나올 속성 지역(RoomZone).
@export var zones: Array[RoomZone] = []

@export_group("Reward")
## 판이 끝날 때 재화 = 처치 수 × reward_per_kill + 클리어한 웨이브 × reward_per_wave + (승리면) victory_bonus.
@export var reward_per_kill: int = 1
@export var reward_per_wave: int = 10
@export var victory_bonus: int = 50
