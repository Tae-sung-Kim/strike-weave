class_name SkillData
extends Resource
# 스킬 정의. 근접/원거리 모두 같은 대미지 계산을 거친다.

## 합성 무기 전용 스킬 이름 앞 표시.
const EXCLUSIVE_MARK: String = "◆"
## 조합·합성으로 만든 스킬·룬·무기 이름 앞 표시.
const FUSED_MARK: String = "★"
## 보스 전리품 스킬 이름 앞 표시.
const TROPHY_MARK: String = "◈"

enum RangeType { MELEE, RANGED }
## STRIKE = 앞 베기, DASH_STRIKE = 커서 쪽으로 미끄러진 뒤 베기, SPIN = 내 주변 한 바퀴, BLOCK = 앞 반원 막기(대미지 없음),
## SLAM = hit_delay 동안 들어 올린 뒤 앞쪽 hit_offset 지점에 반지름 area 원으로 내려찍기.
## RAIN = 커서 쪽에 rain_count개가 시간차로 떨어져 반지름 area 원으로 터진다(Rain 항목).
## LEAP = 돌진처럼 커서 쪽으로 dash_distance를 날아가며(몸은 jump_height만큼 포물선) 착지 때 내 주변 반지름 area 원을 친다.
enum Action { STRIKE, DASH_STRIKE, SPIN, BLOCK, SLAM, LEAP, RAIN }
enum RainStyle { ROCK, COMET, STAR, SHARD, BOLT }
## 칼 모션. 회전·내려찍기·막기는 action으로 정해진다.
enum Motion { SWING, THRUST }

@export var id: StringName
## 비어 있으면 모든 무기가 쓰는 공통 스킬. 값이 있으면 그 무기 종류에서만 쓸 수 있는 전용 스킬.
@export var weapon_types: Array[WeaponData.WeaponType] = []
@export var display_name: String
@export var icon: Texture2D
@export var range_type: RangeType = RangeType.MELEE
@export var action: Action = Action.STRIKE
## true면 조합(스킬 + 스킬)으로 만든 스킬(이름 앞에 ★).
@export var fused: bool = false
@export var motion: Motion = Motion.SWING
## 콤보 규칙용 이름표. 여러 개 가능(베기 + 범위). 속성 태그(불 등)는 element가 더한다. 평타는 비워 둔다.
@export var tags: Array[StringName] = []
@export var damage_multiplier: float = 1.0
@export var area: float = 0.0
## 맞힐 때 거는 상태 효과(출혈 등). 속성 효과(화상·빙결·감전)는 element가 더한다.
@export var effects: Array[StatusEffect] = []
## 공격 모션 시간(초). 모션 중에는 평타도 스킬도 받지 않는다.
@export var motion_time: float = 0.3
## 맞은 적을 밀어내는 초기 속도(px/s).
@export var knockback: float = 0.0
## 쿨타임(초). 쓴 순간부터 돈다. 평타는 0.
@export var cooldown: float = 0.0
## 예고 중인 적을 맞히면 그 적의 공격을 끊는다.
@export var interrupts: bool = false
## 판 밖 해금 비용(재화). 0 = 처음부터 드랍에 나온다.
@export var unlock_cost: int = 0
## 0보다 크면 보스 전리품 스킬: 재화로 못 사고, 보스 러시 보스가 떨군 조각을 이만큼 모으면 해금된다(조각은 소모). 단계 모드 드롭에는 안 나온다.
@export var trophy_shards: int = 0
## 스킬 창에서 고를 수 있는 옵션(SkillOption). 스킬당 하나.
@export var options: Array[SkillOption] = []
## 베기 이펙트 색(속성이 있으면 속성 색).
@export var effect_color: Color = Color(1, 1, 1, 0.7)
## 칸에 끼운 속성 룬(불 베기 = 베기 + 불). 비우면 무속성. 칸의 복사본에서 바꿔 끼운다(with_element).
@export var element: ElementData
## true면 element가 고정 속성: 룬을 끼울 수 없고(with_element가 무시), 이름 앞에 속성이 붙지 않는다. 한 칸 구성에 하나만 장착(LoadoutSetup).
@export var element_locked: bool = false

## 베기·찌르기 부채꼴의 반각(도). 0 = 기본(무기 계열 기본값).
@export var slash_half_angle_deg: float = 0.0
## 부채꼴 안쪽 꼭짓점 위치(0~0.9, 날 끝이 뾰족해짐). -1 = 기본.
@export var slash_apex: float = -1.0
## 회전 베기에서 칼날 수(2 이상이면 별 모양, 0 = 원).
@export var spin_blades: int = 0
@export_group("Slam")
## 들어 올리는 시간(초). 이 뒤에 맞는다. 회피로 끊긴다.
@export var hit_delay: float = 0.0
## 판정 원 중심까지 앞쪽 거리(px).
@export var hit_offset: float = 0.0
## 0보다 크면 원거리 마법: 앞쪽이 아니라 쓸 때의 커서 자리(이 거리 안)에서 터진다. hit_offset은 쓰지 않는다.
@export var cast_range: float = 0.0

@export_group("Dash Strike / Leap")
@export var dash_distance: float = 0.0
@export var dash_time: float = 0.0
## 도약: 몸이 뜨는 높이(px)와 착지 때 터뜨릴 이펙트(먼지 등, EffectPool).
@export var jump_height: float = 0.0
@export var land_effect: PackedScene

@export_group("Block")
## 막는 시간(초). 이 동안 제자리에 선다.
@export var block_time: float = 0.0
## 집중 폭발(지팡이): 쌓인 집중 1회당 이 스킬 대미지에 더하는 배율(0.25 = +25%). 쓰면 집중이 0이 된다. 0이면 꺼짐.
@export var focus_burst: float = 0.0
## 막는 범위(도). 커서 방향 기준 앞쪽.
@export var block_arc_deg: float = 180.0
## 막는 동안 처음 막았을 때 내 주변(area)을 한 번 친다(반발 결계). 대미지는 damage_multiplier.
@export var block_counter: bool = false

@export_group("Ranged Only")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 0.0
## 날아가는 거리(px). 수명 = 거리 ÷ 속도, 1초 이하(GDD).
@export var projectile_range: float = 0.0
## 맞은 자리 폭발 반지름(px). 0 = 폭발 없음(맞은 적만). 폭발이면 반지름 안의 적 모두 같은 대미지.
@export var explode_radius: float = 0.0
## 더 지나갈 수 있는 적 수. 0 = 처음 맞은 적에서 사라짐.
@export var pierce_count: int = 0
## 한 번에 나가는 투사체 수(부채꼴, 콤보 강화 추가분은 별도로 더한다).
@export var multi_shot: int = 1
## 번개 사슬: 맞은 적에게서 chain_range(px) 안의 다른 적에게 최대 chain_count번 튄다(0 = 안 튐). 튈 때마다 대미지가 chain_falloff배(1보다 작게).
@export var chain_count: int = 0
@export var chain_range: float = 90.0
@export_range(0.0, 1.0) var chain_falloff: float = 0.8
## 후퇴 사격: 쏠 때 조준 반대로 이 거리(px)를 recoil_time(초) 동안 물러난다(0 = 제자리).
@export var recoil_distance: float = 0.0
@export var recoil_time: float = 0.15

@export_group("Sound")
## 쓸 때 소리(Sfx id). 내려찍기는 내려칠 때. 비우면 소리 없음.
@export var cast_sfx: StringName = &"swing"
## 맞혔을 때 소리. 막기 스킬은 막아 냈을 때.
@export var hit_sfx: StringName = &"hit"
## 타격 강도: 히트스톱 길이를 정한다(FeelConfig hitstop_light/heavy/finisher). 적을 처치한 타격은 스킬과 상관없이 FINISHER.
enum HitStrength { LIGHT, HEAVY, FINISHER }
@export var hit_strength: HitStrength = HitStrength.LIGHT
## 모션이 이 비율(0~1)만큼 지나면 다음 스킬로 넘어갈 수 있다(1 = 끝까지). 베기·회전만 적용하고 도약·돌진·내려찍기·막기는 항상 끝까지.
@export_range(0.0, 1.0, 0.05) var cancel_point: float = 0.7
## 센 공격(HEAVY 이상) 베기: 휘두르기 전에 칼을 반대쪽으로 젖히는 시간(초). 연출만 넣고 대미지 타이밍은 늦추지 않는다.
@export_range(0.0, 0.2, 0.01) var windup_time: float = 0.06
## 공격할 때 조준 쪽으로 나가는 거리(px). -1 = 몸 모션의 기본값(PlayerMotionFx.lunge_distance).
@export var lunge_distance: float = -1.0


## 콤보 강화 때 개수가 늘 수 있는 행동인가(베기·회전·낙하만. 도약·돌진·내려찍기·막기는 아니다).
func multi_allowed() -> bool:
	return combo_multi and (action == Action.STRIKE or action == Action.SPIN or action == Action.RAIN)


## 콤보·상성·반응 계산에 쓰는 태그: 스킬 태그 + 속성 태그 + (조합 룬이면) 재료 속성 태그. 맞힐 때만 부른다(매 프레임 아님).
func combo_tags() -> Array[StringName]:
	var result: Array[StringName] = tags.duplicate()
	if element != null and element.tag != &"" and not result.has(element.tag):
		result.append(element.tag)
	if element != null:
		for part in element.components:
			if not result.has(part):
				result.append(part)
	return result


## 그림 색: 속성이 있으면 속성 색.
func color() -> Color:
	return element.color if element != null else effect_color


## 속성 룬을 바꿔 끼운 복사본. 원본(.tres)은 그대로. e = null이면 속성을 뺀다.
func with_element(e: ElementData) -> SkillData:
	var copy: SkillData = duplicate()
	if not element_locked:
		copy.element = e
	return copy


## 합성 무기 전용 스킬이면 true(weapon_types에 합성 무기 종류가 있음).
func is_trophy() -> bool:
	return trophy_shards > 0


## 조각을 다 모은 뒤 재화도 내야 열리는 전리품 스킬(고유 속성 스킬). 조각만으로 열리는 보스 러시 전리품은 unlock_cost 0.
func needs_payment() -> bool:
	return is_trophy() and unlock_cost > 0


func is_exclusive() -> bool:
	# 합성 무기 종류만 가진 스킬(부모 무기와 함께 쓰는 고유 속성 스킬은 전용이 아니다).
	if weapon_types.is_empty():
		return false
	for t in weapon_types:
		if not WeaponData.FUSED_PARENTS.has(t):
			return false
	return true


## 스킬 이름(번역). 합성 전용 스킬은 앞에 EXCLUSIVE_MARK를 붙여 눈에 띄게 한다.
func name_text(marked: bool = true) -> String:
	var mark: String = ""
	if marked:
		mark = EXCLUSIVE_MARK if is_exclusive() else (FUSED_MARK if fused else (TROPHY_MARK if is_trophy() else ""))
	return mark + tr(display_name)

## 보이는 이름(번역): 룬 이름 + 스킬 이름(불 베기, Fire Slash). 룬이 없으면 스킬 이름. display_name은 번역 키.
func title(marked: bool = true) -> String:
	return "%s %s" % [element.name_text(), name_text(marked)] if element != null and not element_locked else name_text(marked)


## 화면에 보일 태그: 콤보 태그에서 룬 속성 태그를 뺀다(이름 앞에 이미 "번개 사슬"처럼 붙어 있어 겹쳐 보이지 않게).
func shown_tags() -> Array[StringName]:
	var result: Array[StringName] = combo_tags()
	if element != null and not element_locked:
		result.erase(element.tag)
	return result


## 태그(내부 ID, 예: slash)의 보이는 이름. 번역 키는 TAG_ + 대문자(TAG_SLASH).
static func tag_name(tag: StringName) -> String:
	return TranslationServer.translate("TAG_" + String(tag).to_upper())


## 콤보 태그들을 보이는 이름으로 이어 붙인다(메인 화면 목록).
func tag_text(separator: String) -> String:
	var names: PackedStringArray = []
	for tag in shown_tags():
		names.append(tag_name(tag))
	return separator.join(names)


## 실제로 쓰는 캔슬 지점: 이동·판정이 이어지는 동작은 끝까지(1).
func effective_cancel_point() -> float:
	return cancel_point if action == Action.STRIKE or action == Action.SPIN else 1.0


## 이 무기 종류로 쓸 수 있나(공통 스킬이면 항상 true). 기본 스킬이든 조합 스킬(fused)이든 스킬의 weapon_types에 이 무기 종류가 있어야 한다(무기마다 스킬이 따로, 2026-12-16 사용자 결정).
func usable_with(weapon_type: WeaponData.WeaponType) -> bool:
	if weapon_types.is_empty():
		return true
	for t in WeaponData.skill_types(weapon_type):
		if weapon_types.has(t):
			return true
	return false

@export_group("Rain")
## RAIN 행동: 커서 쪽(rain_range 안)에 시간차로 떨어지는 공격. 기본 개수, 흩어지는 반지름(px), 떨어지는 데 걸리는 시간과 하나씩의 간격(초). 폭발 반지름은 area.
@export var rain_count: int = 1
@export var rain_scatter: float = 60.0
@export var rain_delay: float = 0.6
@export var rain_interval: float = 0.12
@export var rain_range: float = 240.0
## true면 돌 대신 화살이 내려온다(화살비). false면 돌(운석).
@export var rain_arrow: bool = false
## 낙하 모양: ROCK = 둥근 돌(기본), COMET = 큰 불덩이와 긴 꼬리, STAR = 반짝이는 별.
@export var rain_style: RainStyle = RainStyle.ROCK
@export_group("Combo Boost")
## 콤보 강화 때 같은 스킬이 여러 번 나갈 수 있는가(근접은 연타, 원거리는 부채꼴, 낙하는 개수). 막기·도약·돌진·내려찍기는 항상 한 번.
@export var combo_multi: bool = true
## 최대 단계에서 더하는 개수를 이 스킬만 따로 정한다. 0 = 공통 규칙(ComboTable.boost_counts)을 따른다.
@export var combo_extra_count: int = 0
## 최대 단계에서 범위(area·폭발 반지름) 배율. 1 = 변화 없음.
@export var combo_area_scale: float = 1.2
## 공통 규칙(개당 대미지 비율)에 더 곱하는 이 스킬만의 최대 단계 배율. 1 = 공통 규칙 그대로.
@export var combo_damage_scale: float = 1.0
## true면 강화된 타격은 센 타격(히트스톱·흔들림·불꽃이 커짐)으로 친다.
@export var combo_heavy: bool = true


## 목록 한 줄: "이름 · 태그"(이름과 같은 태그는 뺀다). 합성 무기 전용 스킬은 자리가 모자라 이름만.
func list_text(marked: bool = true) -> String:
	var shown: String = title(marked)
	if is_exclusive():
		return shown
	var names: PackedStringArray = []
	for tag in shown_tags():
		var tag_label: String = tag_name(tag)
		if tag_label != tr(display_name):
			names.append(tag_label)
	return shown if names.is_empty() else "%s · %s" % [shown, " ".join(names)]
