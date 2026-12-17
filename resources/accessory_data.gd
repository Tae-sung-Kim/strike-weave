class_name AccessoryData
extends Resource
# 장신구 하나(귀걸이·반지·팔찌). 부위마다 하나씩 장착하고, 능력치 하나를 작게 올린다. 같은 장신구를 또 얻으면 레벨이 오른다.
# 수치는 .tres에서 고친다.

## 부위. 새 값은 맨 뒤에 붙인다(.tres는 숫자로 저장).
enum Slot { EARRING, RING, BRACELET }

@export var id: StringName
@export var slot: Slot = Slot.EARRING
## 번역 키(예: ACC_EARRING_SWIFT).
@export var display_name: String
## 올리는 능력치(AccessoryBonus의 종류 이름).
@export var stat: StringName = &"move"
## 레벨 1부터의 값(개수 = 최대 레벨). 종류별 단위는 AccessoryBonus 참고.
@export var values: PackedFloat32Array = PackedFloat32Array()
## 바닥 아이템·목록에서 쓰는 색.
@export var color: Color = Color(1, 0.85, 0.3)
## true면 보스 러시 보스만 떨어뜨리는 "보스 전리품"(단계 모드에서는 안 나온다). 목록에서 금빛 표식이 붙는다.
@export var boss_trophy: bool = false


## 이름 앞에 보스 전리품 표식을 붙인 글자(목록·줍기 알림용).
func label_text() -> String:
	return TranslationServer.translate("ACC_TROPHY_TAG") % name_text() if boss_trophy else name_text()


func name_text() -> String:
	return TranslationServer.translate(display_name)


func max_level() -> int:
	return values.size()


## level(1부터) 단계의 값. 범위를 벗어나면 끝값, 값이 없으면 0.
func value_at(level: int) -> float:
	if values.is_empty() or level <= 0:
		return 0.0
	return values[mini(level, values.size()) - 1]
