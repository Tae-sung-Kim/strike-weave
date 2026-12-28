class_name ElementData
extends Resource
# 속성 룬 하나(불·물·번개 등). 스킬 칸에 하나 끼우면 콤보 태그·상태 효과·그림이 더해진다(SkillData.element).
# 상성은 tag로 ComboTable.affinity_rules가 정한다.

@export var id: StringName
@export var display_name: String
## 콤보·상성 규칙용 이름표(예: 불). 스킬 태그에 더해진다.
@export var tag: StringName
## true면 합성으로 만든 룬(이름 앞에 ★).
@export var fused: bool = false
## 조합 룬이 재료로 가진 기본 속성 태그들(예: 마그마 = 불·땅). 속성 연계(순서 콤보·상성·상태 반응)에서 이 태그들도 가진 것으로 친다.
@export var components: Array[StringName] = []
## 베기·투사체·폭발 색. 스킬 effect_color 대신 쓴다.
@export var color: Color = Color(1, 1, 1, 0.8)
## 맞힐 때 더 거는 상태 효과(화상·빙결·감전 등).
@export var effects: Array[StatusEffect] = []
## 베기 부채꼴 재질(비우면 단색), 휘두를 때 파티클, 맞은 자리 이펙트(EffectPool). 비우면 없음.
@export var slash_material: Material
@export var swing_particles: PackedScene
@export var hit_effect: PackedScene
## 범위 타격(베기·회전·내려찍기 등) 자리에 잠깐 남는 바닥 자국(GroundMark 씬). 없으면 안 남긴다.
@export var ground_mark: PackedScene
## 조합 속성의 그림: 여기 넣은 두 속성의 이펙트(베기·타격·바닥 자국)를 겹쳐 쓴다(앞 = 밑그림, 뒤 = 그 위). 비우면 자기 것.
## 타입이 Resource인 이유: 자기 클래스 배열이면 스크립트가 자기를 물고 있어 종료 때 풀리지 않는다.
@export var look_parts: Array[Resource] = []
## 맞힌 적을 더 밀어내는 힘(px/s, 스킬 knockback에 더한다). 바람 룬이 쓴다.
@export var knockback_add: float = 0.0


## 그림을 가져올 속성들(조합 속성은 재료 둘, 아니면 자기 자신).
func looks() -> Array[Resource]:
	if look_parts.is_empty():
		return [self]
	return look_parts


## 보이는 이름(번역). 합성 룬은 앞에 ★.
func name_text() -> String:
	return (SkillData.FUSED_MARK if fused else "") + tr(display_name)
