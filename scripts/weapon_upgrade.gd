class_name WeaponUpgrade
extends RefCounted
# 순수 함수: 무기 강화 단계 → 대미지·비용·성공 확률·결과, 적 강함 배율.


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


enum Result { CANNOT, SUCCESS, FAIL, DROP }


## level → level+1 성공 확률(bonus = 연속 실패 보정). 표가 모자라면 1.
static func success_rate(weapon: WeaponData, level: int, bonus: float = 0.0) -> float:
	if level < 0 or level >= weapon.success_rates.size():
		return 1.0
	return Pity.apply(clampf(weapon.success_rates[level], 0.0, 1.0), bonus)


## level에서 실패하면 한 단계 떨어지는가: drop_from_level 이상이고, 지켜지는 단계(hold_levels)가 아니다.
static func drops_on_fail(weapon: WeaponData, level: int) -> bool:
	return level > 0 and level >= weapon.drop_from_level and not weapon.hold_levels.has(level)


## 한 번 강화해 본 결과(비용·재화 검사는 부르는 쪽).
static func roll(weapon: WeaponData, level: int, rng: RandomNumberGenerator, bonus: float = 0.0) -> Result:
	if rng.randf() < success_rate(weapon, level, bonus):
		return Result.SUCCESS
	return Result.DROP if drops_on_fail(weapon, level) else Result.FAIL


## 결과에 따른 새 단계.
static func next_level(level: int, result: Result) -> int:
	match result:
		Result.SUCCESS:
			return level + 1
		Result.DROP:
			return level - 1
	return level


## 적 강함 배율 = 지금 대미지 ÷ 0강 대미지(무기와 같은 비율). 끄거나 0강 대미지가 0이면 1.
static func enemy_power(weapon: WeaponData, level: int) -> float:
	var base: int = damage(weapon, 0)
	if not weapon.enemies_scale_with_level or base <= 0:
		return 1.0
	return float(damage(weapon, level)) / base
