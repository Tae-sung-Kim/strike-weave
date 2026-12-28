class_name AccessoryData
extends Resource
# 장신구 하나(귀걸이·반지·팔찌). 부위마다 하나씩 장착하고, 기본 능력치 하나(범위 안 랜덤)와 랜덤 추가 옵션을 가진다. 같은 장신구도 낱개마다 수치가 다르다(AccessoryItems).
# 수치는 .tres에서 고친다.

## 부위. 새 값은 맨 뒤에 붙인다(.tres는 숫자로 저장).
enum Slot { EARRING, RING, BRACELET }

@export var id: StringName
@export var slot: Slot = Slot.EARRING
## 번역 키(예: ACC_EARRING_SWIFT).
@export var display_name: String
## 올리는 능력치(AccessoryBonus의 종류 이름).
@export var stat: StringName = &"move"
## 기본 능력치 범위. 얻을 때 이 안에서 랜덤으로 정해진다(낱개마다 다름). 종류별 단위는 AccessoryBonus 참고.
@export var value_min: float = 0.01
@export var value_max: float = 0.05
## 바닥 아이템·목록에서 쓰는 색.
@export var color: Color = Color(1, 0.85, 0.3)
## true면 보스 러시 보스만 떨어뜨리는 "보스 전리품"(단계 모드에서는 안 나온다). 목록에서 금빛 표식이 붙는다.
@export var boss_trophy: bool = false

## 떨어진 단계에 따른 수치 상한(범위 안 위치). 드랍할 때 복사본에만 넣는다(RunLoot).
var roll_cap: float = 1.0


## 이름 앞에 보스 전리품 표식을 붙인 글자(목록·줍기 알림용).
func label_text() -> String:
	return TranslationServer.translate("ACC_TROPHY_TAG") % name_text() if boss_trophy else name_text()


func name_text() -> String:
	return TranslationServer.translate(display_name)


## 범위 안 위치 roll(0~1)의 값.
func value_of(roll: float) -> float:
	return lerpf(value_min, value_max, clampf(roll, 0.0, 1.0))
