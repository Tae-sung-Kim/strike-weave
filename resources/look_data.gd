class_name LookData
extends Resource
# 책임: 캐릭터 외형 선택지 하나(머리카락·모자 장식 도형). 능력 차이는 없고 겉모습만 다르다. 몸 윤곽과 옷은 OutfitData가 정한다.
# 도형은 PlayerOutfit이 옷 장식과 같은 방식(얼굴 밑)으로 얹는다.

@export var id: StringName
## 번역 키(예: LOOK_MALE). 코드는 tr()로 읽는다.
@export var display_name: String
## 머리카락·리본 등 덧붙이는 도형과 색(같은 순서, 같은 개수).
@export var extra_polygons: Array[PackedVector2Array] = []
@export var extra_colors: PackedColorArray = PackedColorArray()
## 얼굴 앞에 얹는 도형(앞머리, 속눈썹, 볼터치, 눈썹 등)과 색. 얼굴·눈 위에 그린다.
@export var front_polygons: Array[PackedVector2Array] = []
@export var front_colors: PackedColorArray = PackedColorArray()
