class_name LookData
extends Resource
# 책임: 캐릭터 외형 부위 하나(성별 얼굴 / 머리 모양 / 장식). 세 부위를 하나씩 골라 겹쳐 입는다. 능력 차이는 없고 겉모습만 다르다. 몸 윤곽과 옷은 OutfitData가 정한다.
# 도형은 PlayerOutfit이 옷 장식과 같은 방식(얼굴 밑)으로 얹는다.

## 부위. 새 값은 맨 뒤에 붙인다(.tres는 숫자로 저장).
enum Slot { GENDER, HAIR, ACCESSORY }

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
