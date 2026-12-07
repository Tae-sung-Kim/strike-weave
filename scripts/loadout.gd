class_name Loadout
extends RefCounted
# 순수 함수: 웨이브 사이 정비. 가방(bag)의 룬·스킬을 스킬 칸(slots)에 끼운다. 빠진 것은 가방으로 돌아간다(잃지 않음).
# 칸은 판 안 복사본이라 고쳐도 원본 .tres는 그대로.


## bag[bag_index]를 slots[slot]에 끼운다. 끼웠으면 true.
## 룬: 칸의 스킬 속성을 바꾸고 원래 룬은 가방으로. 빈 칸에는 못 끼운다.
## 스킬: 칸에 넣고 원래 스킬(룬·강화 그대로)은 가방으로.
static func equip(slots: Array[SkillData], bag: Array[Resource], bag_index: int, slot: int) -> bool:
	if bag_index < 0 or bag_index >= bag.size() or slot < 0 or slot >= slots.size():
		return false
	var item: Resource = bag[bag_index]
	var current: SkillData = slots[slot]
	if item is ElementData:
		if current == null:
			return false
		bag.remove_at(bag_index)
		if current.element != null:
			bag.append(current.element)
		slots[slot] = current.with_element(item)
		return true
	if item is SkillData:
		bag.remove_at(bag_index)
		if current != null:
			bag.append(current)
		slots[slot] = (item as SkillData).duplicate()
		return true
	return false
