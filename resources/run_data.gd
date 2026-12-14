class_name RunData
extends Resource
# 한 판 정의: 웨이브 순서, 웨이브 사이 흐름, 경험치·레벨업 수치.

@export var waves: Array[WaveData] = []
## 레벨업이 없을 때 웨이브 사이 쉬는 시간(초).
@export var wave_break_time: float = 0.15
## 레벨업을 고른 뒤 다음 웨이브까지 쉬는 시간(초).
@export var pick_break_time: float = 0.15
## 웨이브 사이 회복량 = 최대 체력 × 이 비율.
@export var heal_ratio: float = 0.3

@export_group("Level Up")
## 다음 레벨까지 경험치 = xp_base + xp_step × (레벨 - 1).
@export var xp_base: int = 4
@export var xp_step: int = 2
## 판 시작 때 칸에 넣는 스킬(앞 칸부터).
@export var start_skills: Array[SkillData] = []
## 레벨업에서 새 스킬로 나올 수 있는 스킬.
@export var skill_pool: Array[SkillData] = []
@export var choice_count: int = 3
## 레벨업 카드에 새 스킬도 나오는가. false = 강화만(새 스킬은 드랍으로, GDD 2026-12-07 결정).
@export var level_up_new_skills: bool = false
## 강화 한 번: 대미지 배율 × (1 + 이 값).
@export var upgrade_damage_step: float = 0.2
## 강화 한 번: 쿨타임 × (1 - 이 값).
@export var upgrade_cooldown_step: float = 0.1
## 스킬 하나당 최대 강화 횟수.
@export var max_upgrades: int = 3

@export_group("Drop")
## 떨어질 수 있는 속성 룬. 스킬은 skill_pool 중 해금된 것(둘 다 판이 끝나면 보관함으로).
@export var drop_runes: Array[ElementData] = []
## 드랍이 룬일 확률(나머지는 스킬. 줄 스킬이 없으면 룬).
@export_range(0.0, 1.0) var rune_drop_ratio: float = 0.6
## 장신구 목록(귀걸이·반지·팔찌). 떨어질 수 있는 전부.
@export var accessories: Array[AccessoryData] = []
## 드랍이 장신구일 확률(먼저 판정, 나머지는 룬·스킬 조각). 보스 단계의 보스는 단계 모드에서 반드시 하나 떨어뜨린다.
@export_range(0.0, 1.0) var accessory_drop_ratio: float = 0.08
## 스킬 조합표(메인 스킬 창). 태그 규칙.
@export var fusions: Array[FusionRecipe] = []
## 룬 합성표(메인 스킬 창). 재료 룬은 보관함에서 소비된다.
@export var rune_fusions: Array[RuneRecipe] = []

@export_group("Permanent Skill Upgrade")
## 스킬 영구 강화 최대 단계.
@export var skill_max_level: int = 8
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
## 문 선택에 나올 속성 지역(RoomZone).
@export var zones: Array[RoomZone] = []
## 문 선택에 보일 문 수.
@export var door_count: int = 3

@export_group("Reward")
## 판이 끝날 때 재화 = 처치 수 × reward_per_kill + 클리어한 웨이브 × reward_per_wave + (승리면) victory_bonus.
@export var reward_per_kill: int = 1
@export var reward_per_wave: int = 10
@export var victory_bonus: int = 50
