class_name LookSelect
extends RefCounted
# 순수 함수: 외형 부위 고르기. 부위마다 저장된 id가 있으면 그것, 없으면 그 부위 첫 항목(기본).

## 세이브 `selected_look` 딕셔너리의 부위별 키(LookData.Slot 순서).
const KEYS: Array[String] = ["gender", "hair", "accessory", "headgear", "face", "cloak", "gloves", "shoes", "weapon_skin"]
## 외형 창에 보이는 부위 순서(LookData.Slot 값).
const ORDER: Array[int] = [0, 1, 3, 4, 2, 5, 6, 7, 8]


## 이 부위의 선택지(목록 순서).
static func of_slot(looks: Array[LookData], slot: LookData.Slot) -> Array[LookData]:
	var out: Array[LookData] = []
	for look in looks:
		if look != null and look.slot == slot:
			out.append(look)
	return out


static func pick(looks: Array[LookData], slot: LookData.Slot, selected_id: String) -> LookData:
	var options: Array[LookData] = of_slot(looks, slot)
	for look in options:
		if String(look.id) == selected_id:
			return look
	return options[0] if not options.is_empty() else null


## 현재 항목에서 step(-1/+1)만큼 옮긴 항목(양 끝은 반대편으로 이어진다). 선택지가 없으면 null.
static func shifted(looks: Array[LookData], slot: LookData.Slot, current_id: String, step: int) -> LookData:
	var options: Array[LookData] = of_slot(looks, slot)
	if options.is_empty():
		return null
	var index: int = options.find(pick(looks, slot, current_id))
	return options[posmod(index + step, options.size())]


## 저장된 선택(selected: 키 → id)으로 입을 부위 목록(LookData.Slot 순서). 선택지가 없는 부위는 빠진다.
static func parts(looks: Array[LookData], selected: Dictionary) -> Array[LookData]:
	var out: Array[LookData] = []
	for slot in KEYS.size():
		var look: LookData = pick(looks, slot as LookData.Slot, String(selected.get(KEYS[slot], "")))
		if look != null:
			out.append(look)
	return out


## 재화로 사야 하는 외형인가(업적 보상이 아니고 값이 있다).
static func for_sale(look: LookData) -> bool:
	return look.achievement == &"" and look.price > 0


## worn 가운데 아직 안 산(owned에 없는) 판매 외형의 값 합.
static func cost(worn: Array[LookData], owned: Array) -> int:
	var total: int = 0
	for look in worn:
		if for_sale(look) and not owned.has(String(look.id)):
			total += look.price
	return total


## worn 가운데 이 부위 외형(없으면 null).
static func worn_in(worn: Array[LookData], slot: LookData.Slot) -> LookData:
	for look in worn:
		if look != null and look.slot == slot:
			return look
	return null


## 고른 성별(id)에 맞는 외형인가(성별 전용이 아니면 늘 맞음).
static func fits_gender(look: LookData, gender_id: String) -> bool:
	return look.gender == &"" or String(look.gender) == gender_id


## 고른 값(부위 키 → id)에서 고른 성별에 안 맞는 외형을 기본("")으로 바꾼 복사본. 옛 세이브(남녀 공용이던 장식)용.
static func fit_gender(looks: Array[LookData], selected: Dictionary) -> Dictionary:
	var out: Dictionary = selected.duplicate()
	var gender: String = String(pick(looks, LookData.Slot.GENDER, String(out.get("gender", ""))).id)
	for look in looks:
		if not fits_gender(look, gender) and out.get(KEYS[look.slot], "") == String(look.id):
			out[KEYS[look.slot]] = ""
	return out
