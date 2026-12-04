class_name WeaponUpgrade
extends RefCounted
# 순수 함수: 무기 강화 단계 → 대미지·비용.


## 단계(0~max_level)의 대미지 = base_damage + 단계 × damage_per_level.
static func damage(weapon: WeaponData, level: int) -> int:
	return weapon.base_damage + clampi(level, 0, weapon.max_level) * weapon.damage_per_level


## level에서 다음 단계로 올리는 비용. 최대 단계이거나 비용 표가 모자라면 -1.
static func cost(weapon: WeaponData, level: int) -> int:
	if level < 0 or level >= weapon.max_level or level >= weapon.upgrade_costs.size():
		return -1
	return weapon.upgrade_costs[level]


static func can_upgrade(currency: int, weapon: WeaponData, level: int) -> bool:
	var c: int = cost(weapon, level)
	return c >= 0 and currency >= c
