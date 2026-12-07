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


## 조합 고르기 위치: 칸(SLOT) 또는 가방(BAG)과 번호.
const SLOT: int = 0
const BAG: int = 1


static func pick_item(slots: Array[SkillData], bag: Array[Resource], pick: Vector2i) -> SkillData:
	if pick.x == SLOT and pick.y >= 0 and pick.y < slots.size():
		return slots[pick.y]
	if pick.x == BAG and pick.y >= 0 and pick.y < bag.size():
		return bag[pick.y] as SkillData
	return null


## 두 스킬을 조합한다. 성공하면 두 스킬이 빠지고(칸은 비고, 끼워 둔 룬은 가방으로) 결과 스킬이 가방에 들어간다.
## 같은 자리를 두 번 골랐거나 조합표에 없거나 결과 스킬을 이미 가졌으면(재료 자신은 제외) 아무것도 안 바꾸고 null.
static func fuse(slots: Array[SkillData], bag: Array[Resource], p: Vector2i, q: Vector2i, recipes: Array[FusionRecipe]) -> SkillData:
	if p == q:
		return null
	var x: SkillData = pick_item(slots, bag, p)
	var y: SkillData = pick_item(slots, bag, q)
	var result: SkillData = Fusion.find(x, y, recipes)
	if result == null or (owns(slots, bag, result.id) and result.id != x.id and result.id != y.id):
		return null
	for s in [x, y]:
		if s.element != null:
			bag.append(s.element)
	# 가방에서는 뒤 번호부터 빼야 앞 번호가 안 밀린다.
	var bag_picks: Array[int] = []
	for pick in [p, q]:
		if pick.x == SLOT:
			slots[pick.y] = null
		else:
			bag_picks.append(pick.y)
	bag_picks.sort()
	bag_picks.reverse()
	for i in bag_picks:
		bag.remove_at(i)
	bag.append(result.duplicate())
	return result


## 이 id의 스킬이 칸이나 가방에 있는가(같은 id는 한 개라는 드랍·강화 전제를 지키려고).
static func owns(slots: Array[SkillData], bag: Array[Resource], id: StringName) -> bool:
	for s in slots:
		if s != null and s.id == id:
			return true
	for item in bag:
		if item is SkillData and (item as SkillData).id == id:
			return true
	return false
