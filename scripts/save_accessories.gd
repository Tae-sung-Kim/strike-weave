class_name SaveAccessories
extends RefCounted
# 책임: 세이브의 장신구 낱개 관리(얻기·장착·판매·같은 부위 조합). SaveManager.acc로 쓴다. 저장은 부르는 쪽이 한다.
# 낱개 형식과 수치는 AccessoryItems, 규칙은 AccessoryBonus.RULES(data/accessories/rules.tres).

var s: Node
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(manager: Node) -> void:
	s = manager
	rng.randomize()


func items() -> Array:
	return s.data["accessories"]


func equipped() -> Dictionary:
	return s.data["equipped_accessories"]


func rules() -> AccessoryRules:
	return AccessoryBonus.RULES


## 하나를 새로 뽑아 넣는다(보스 전리품은 옵션이 많고 수치 하한이 높다). 부위가 비어 있으면 자동 장착.
## 보관함이 꽉 찼으면 넣지 않고 바로 팔아 재화로 바꾼다. 넣은 낱개(팔았으면 빈 값)를 돌려준다.
func gain(def: AccessoryData, rare: bool = false) -> Dictionary:
	if items().size() >= rules().max_items:
		s.add_currency(sell_price_of(def))
		return {}
	var item: Dictionary = AccessoryItems.roll(def, rules(), rng, rare or def.boss_trophy)
	item["uid"] = AccessoryItems.next_uid(items())
	items().append(item)
	var key: String = AccessoryBonus.slot_key(def.slot)
	if int(equipped().get(key, 0)) == 0:
		equipped()[key] = item["uid"]
	return item


func sell_price_of(def: AccessoryData) -> int:
	return rules().trophy_sell_price if def.boss_trophy else rules().sell_price


func is_equipped(uid: int) -> bool:
	return equipped().values().has(uid)


## 낱개를 장착한다(같은 부위의 다른 것은 풀린다). 없으면 false.
func equip(uid: int, defs: Array[AccessoryData]) -> bool:
	var it: Dictionary = AccessoryItems.find(items(), uid)
	var def: AccessoryData = AccessoryBonus.find(defs, it.get("id", "")) if not it.is_empty() else null
	if def == null:
		return false
	equipped()[AccessoryBonus.slot_key(def.slot)] = uid
	return true


func unequip(slot_key: String) -> void:
	equipped().erase(slot_key)


## 판다(장착 중이면 안 됨). 받은 재화(못 팔면 0).
func sell(uid: int, defs: Array[AccessoryData]) -> int:
	var it: Dictionary = AccessoryItems.find(items(), uid)
	var def: AccessoryData = AccessoryBonus.find(defs, it.get("id", "")) if not it.is_empty() else null
	if def == null or is_equipped(uid):
		return 0
	items().erase(it)
	var price: int = sell_price_of(def)
	s.add_currency(price)
	return price


## 조합할 수 있나: 정해진 개수, 모두 같은 부위, 장착 중인 것 없음, 재화 충분.
func can_fuse(uids: Array, defs: Array[AccessoryData]) -> bool:
	if uids.size() != rules().fuse_count or s.get_currency() < rules().fuse_cost:
		return false
	var slot: int = -1
	for uid in uids:
		var it: Dictionary = AccessoryItems.find(items(), uid)
		var def: AccessoryData = AccessoryBonus.find(defs, it.get("id", "")) if not it.is_empty() else null
		if def == null or is_equipped(uid) or (slot >= 0 and def.slot != slot):
			return false
		slot = def.slot
	return true


## 같은 부위 fuse_count개를 넣어 같은 부위 새 장신구 하나를 만든다(옵션 1~2개, 재료가 모두 보스 전리품이면 전리품). 재료 수치가 좋을수록 기본 능력치 하한이 오른다.
## 만든 낱개(못 하면 빈 값).
func fuse(uids: Array, defs: Array[AccessoryData]) -> Dictionary:
	if not can_fuse(uids, defs):
		return {}
	var trophy: bool = true
	var roll_sum: float = 0.0
	var slot: AccessoryData.Slot = AccessoryData.Slot.EARRING
	for uid in uids:
		var it: Dictionary = AccessoryItems.find(items(), uid)
		var def: AccessoryData = AccessoryBonus.find(defs, it["id"])
		trophy = trophy and def.boss_trophy
		roll_sum += it["roll"]
		slot = def.slot
	var pool: Array[AccessoryData] = AccessoryItems.fuse_pool(defs, slot, trophy)
	if pool.is_empty():
		return {}
	for uid in uids:
		items().erase(AccessoryItems.find(items(), uid))
	s.add_currency(-rules().fuse_cost)
	var st: Dictionary = s.data["achievements"]["stats"]
	st[AchievementRules.FUSIONS] = float(st.get(AchievementRules.FUSIONS, 0.0)) + 1.0
	var item: Dictionary = AccessoryItems.roll(pool[rng.randi_range(0, pool.size() - 1)], rules(), rng, true, roll_sum / uids.size() * rules().fuse_roll_keep)
	item["uid"] = AccessoryItems.next_uid(items())
	items().append(item)
	return item
