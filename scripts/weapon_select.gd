class_name WeaponSelect
extends RefCounted
# 순수 함수: 무기 고르기. 해금한 무기만 쓸 수 있고, 안 되면 첫 무기(기본 무기)로 돌아간다.


static func is_unlocked(weapon: WeaponData, unlocked_ids: Array) -> bool:
	return weapon.unlock_cost <= 0 or unlocked_ids.has(String(weapon.id))


## 이 무기를 지금 해금하는 값. 무기 종류와 상관없이 몇 번째로 사느냐로 정한다(costs[n] = n번째 구매, 넘치면 마지막 값). costs가 비면 무기 자신의 unlock_cost.
static func price(weapon: WeaponData, unlocked_ids: Array, costs: PackedInt32Array = PackedInt32Array()) -> int:
	if costs.is_empty():
		return weapon.unlock_cost
	return costs[mini(unlocked_ids.size(), costs.size() - 1)]


static func can_unlock(currency: int, weapon: WeaponData, unlocked_ids: Array, costs: PackedInt32Array = PackedInt32Array()) -> bool:
	return not is_unlocked(weapon, unlocked_ids) and currency >= price(weapon, unlocked_ids, costs)


## 쓸 무기: selected_id가 해금된 무기면 그것, 아니면 목록의 첫 무기. 목록이 비면 null.
static func pick(weapons: Array[WeaponData], selected_id: String, unlocked_ids: Array) -> WeaponData:
	for w in weapons:
		if w != null and String(w.id) == selected_id and is_unlocked(w, unlocked_ids):
			return w
	return weapons[0] if not weapons.is_empty() else null


## 계열별로 묶은 순서: 기본 무기 뒤에 그 계열 합성 무기(검, 마검, 지팡이, 마도 홀, 활, 저격 석궁). 목록 순서는 weapons 그대로 유지한다.
static func grouped(weapons: Array[WeaponData]) -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for base in weapons:
		if WeaponData.FUSED_PARENTS.has(base.weapon_type):
			continue
		out.append(base)
		for w in weapons:
			if WeaponData.FUSED_PARENTS.get(w.weapon_type, [null])[0] == base.weapon_type:
				out.append(w)
	return out
