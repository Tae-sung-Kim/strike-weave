class_name OutfitData
extends Resource
# 책임: 캐릭터 옷 하나(색과 도형). 비워 둔 값(색 알파 0, 빈 도형)은 "바꾸지 않음"이라 base나 기본 옷(지팡이 마법사)이 그대로 보인다.
# 합성 무기는 base에 자기 계열 옷을 걸고 포인트 장식(extra_*)만 더한다. 적용은 PlayerOutfit이 한다.

## 먼저 입는 옷. 이 옷의 값이 그 위에 덮어쓴다.
@export var base: OutfitData

@export_group("Colors")
## 망토 겉감(몸), 안감, 모자 챙(검: 머리띠, 활: 후드 테두리), 모자(검: 깃털, 활: 후드 끝), 목 띠.
@export var robe_color: Color = Color(0, 0, 0, 0)
@export var lining_color: Color = Color(0, 0, 0, 0)
@export var brim_color: Color = Color(0, 0, 0, 0)
@export var hat_color: Color = Color(0, 0, 0, 0)
@export var scarf_color: Color = Color(0, 0, 0, 0)
## 강화 장식(빛줄, 보석, 기운, 후광)의 색. 합성 무기는 포인트 색.
@export var glow_color: Color = Color(0, 0, 0, 0)

@export_group("Shapes")
## 몸(망토) 윤곽. 바깥 테두리도 같이 바뀐다.
@export var body_polygon: PackedVector2Array = PackedVector2Array()
@export var brim_polygon: PackedVector2Array = PackedVector2Array()
@export var hat_polygon: PackedVector2Array = PackedVector2Array()
@export var lining_polygon: PackedVector2Array = PackedVector2Array()

@export_group("Extras")
## 덧붙이는 장식(어깨 보호대, 화살통, 포인트 장식 등). 도형과 색은 같은 순서로 짝을 이룬다. 얼굴 위에는 겹치지 않게 그린다.
@export var extra_polygons: Array[PackedVector2Array] = []
@export var extra_colors: PackedColorArray = PackedColorArray()


## 강화 장식 색: 입는 순서의 뒤쪽(가장 나중에 입은 옷)에서 값이 있는 것. 없으면 흰색.
func glow() -> Color:
	var list: Array[OutfitData] = chain()
	for i in range(list.size() - 1, -1, -1):
		if list[i].glow_color.a > 0.0:
			return list[i].glow_color
	return Color.WHITE


## base부터 이 옷까지 입는 순서(먼저 입는 것이 앞). 순환 참조는 끊는다.
func chain() -> Array[OutfitData]:
	var list: Array[OutfitData] = []
	var current: OutfitData = self
	while current != null and not list.has(current) and list.size() < 4:
		list.push_front(current)
		current = current.base
	return list
