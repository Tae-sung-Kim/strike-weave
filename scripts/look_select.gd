class_name LookSelect
extends RefCounted
# 순수 함수: 외형 부위 고르기. 부위(성별·머리·장식)마다 저장된 id가 있으면 그것, 없으면 그 부위 첫 항목.

## 세이브 `selected_look` 딕셔너리의 부위별 키(LookData.Slot 순서).
const KEYS: Array[String] = ["gender", "hair", "accessory"]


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


## 저장된 선택(selected: 키 → id)으로 입을 부위 목록(성별, 머리, 장식 순서).
static func parts(looks: Array[LookData], selected: Dictionary) -> Array[LookData]:
	var out: Array[LookData] = []
	for slot in KEYS.size():
		var look: LookData = pick(looks, slot as LookData.Slot, String(selected.get(KEYS[slot], "")))
		if look != null:
			out.append(look)
	return out
