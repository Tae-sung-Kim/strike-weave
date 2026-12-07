class_name WeaponSelect
extends RefCounted
# 순수 함수: 무기 고르기. 해금한 무기만 쓸 수 있고, 안 되면 첫 무기(기본 무기)로 돌아간다.


static func is_unlocked(weapon: WeaponData, unlocked_ids: Array) -> bool:
	return weapon.unlock_cost <= 0 or unlocked_ids.has(String(weapon.id))


static func can_unlock(currency: int, weapon: WeaponData, unlocked_ids: Array) -> bool:
	return not is_unlocked(weapon, unlocked_ids) and currency >= weapon.unlock_cost


## 쓸 무기: selected_id가 해금된 무기면 그것, 아니면 목록의 첫 무기. 목록이 비면 null.
static func pick(weapons: Array[WeaponData], selected_id: String, unlocked_ids: Array) -> WeaponData:
	for w in weapons:
		if w != null and String(w.id) == selected_id and is_unlocked(w, unlocked_ids):
			return w
	return weapons[0] if not weapons.is_empty() else null
