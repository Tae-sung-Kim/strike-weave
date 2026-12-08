class_name WeaponBonus
extends RefCounted
# 순수 함수: 무기 강화 단계 보너스. 단계에 닿은 항목의 값을 종류별로 합친다.

const CHAIN_TIME: StringName = &"chain_time"
const MOVE: StringName = &"move"
const ATTACK_SPEED: StringName = &"attack_speed"
const TRAIT: StringName = &"trait"
const FOCUS_MAX: StringName = &"focus_max"


## level 이상의 요구 단계를 채운 항목 중 kind인 것의 값 합.
static func total(weapon: WeaponData, level: int, kind: StringName) -> float:
	var sum: float = 0.0
	for i in mini(weapon.bonus_levels.size(), mini(weapon.bonus_kinds.size(), weapon.bonus_values.size())):
		if weapon.bonus_kinds[i] == kind and level >= weapon.bonus_levels[i]:
			sum += weapon.bonus_values[i]
	return sum
