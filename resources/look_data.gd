class_name LookData
extends Resource
# 책임: 캐릭터 외형 부위 하나(성별·머리 모양·머리 장식·머리쓰개·얼굴·망토·장갑·신발·무기 모양). 부위마다 하나씩 골라 겹쳐 입는다. 능력 차이는 없고 겉모습만 다르다. 몸 윤곽과 옷은 OutfitData가 정한다.
# 도형은 PlayerOutfit이 옷 장식과 같은 방식(얼굴 밑)으로 얹는다.

## 부위. 새 값은 맨 뒤에 붙인다(.tres는 숫자로 저장).
## ACCESSORY = 장식(리본·머리핀·안경·안대 등). 투구(HEADGEAR)는 무기 기본 모자를 대신할 수 있다. FACE는 v33에서 ACCESSORY에 합쳐 비어 있다(세이브 키·번호 유지용).
enum Slot { GENDER, HAIR, ACCESSORY, HEADGEAR, FACE, CLOAK, GLOVES, SHOES, WEAPON_SKIN, OUTFIT }

@export var id: StringName
@export var slot: Slot = Slot.GENDER
## 번역 키(예: LOOK_MALE). 코드는 tr()로 읽는다.
@export var display_name: String
## 머리카락·리본 등 덧붙이는 도형과 색(같은 순서, 같은 개수). 얼굴 밑에 깔린다.
@export var extra_polygons: Array[PackedVector2Array] = []
@export var extra_colors: PackedColorArray = PackedColorArray()
## 얼굴 앞에 얹는 도형(앞머리, 속눈썹, 볼터치, 눈썹, 안대 등)과 색. 얼굴·눈 위에 그린다.
@export var front_polygons: Array[PackedVector2Array] = []
@export var front_colors: PackedColorArray = PackedColorArray()
## 몸 실루엣(성별): 어깨(가슴 위) 너비 배율, 옷자락(아래) 너비 배율. 1이면 옷 그대로.
@export var shoulder_scale: float = 1.0
@export var hem_scale: float = 1.0
## 비어 있지 않으면 이 업적(AchievementData.id)을 달성해야 고를 수 있다(업적 보상 외형).
@export var achievement: StringName = &""
## 0보다 크면 재화로 사야 고를 수 있다(업적 보상이 아닐 때). 0이고 업적도 없으면 처음부터 있다.
@export var price: int = 0
## 머리쓰개: 켜면 무기 옷의 기본 모자(투구·고깔·후드)를 벗기고 이것만 쓴다.
@export var replaces_hat: bool = false
## 성별 눈 크기 배율(각 눈 가운데 기준). 1이면 그대로.
@export var eye_scale: Vector2 = Vector2.ONE
## 성별 전용(빈 값 = 모두). 외형 창은 고른 성별에 맞는 것만 보인다(머리 장식 등).
@export var gender: StringName = &""
## 덧칠 색(알파 0 = 안 바꿈): 장갑은 손, 신발은 발, 무기 모양은 칼날·베기 궤적 색.
@export var tint: Color = Color(0, 0, 0, 0)
## 의상(OUTFIT) 칸: 무기 옷 위에 덮어입는 옷. 비면 무기 옷 그대로.
@export var outfit: OutfitData
## 보이는 효과(능력치 없음): "trail" = 강화 전에도 베기 궤적(무기 모양), "motes" = fx_offset에서 빛 조각이 떠오름(망토·신발).
@export var fx: StringName = &""
@export var fx_color: Color = Color.WHITE
@export var fx_offset: Vector2 = Vector2.ZERO
