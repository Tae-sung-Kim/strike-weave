class_name DodgeRule
extends RefCounted
# 순수 함수: 무기별 회피 종류(WeaponData.DodgeKind)에 따른 이동 방향과 겉모습.

const BLINK_ALPHA: float = 0.1


## 회피 이동 방향. 뒷걸음은 조준 반대 방향, 나머지는 조준 방향.
static func direction(kind: WeaponData.DodgeKind, aim_angle: float) -> Vector2:
	var dir: Vector2 = Vector2.from_angle(aim_angle)
	return -dir if kind == WeaponData.DodgeKind.BACKSTEP else dir


## 회피 중 몸 투명도. 순간이동은 거의 사라진다.
static func alpha(kind: WeaponData.DodgeKind, default_alpha: float) -> float:
	return BLINK_ALPHA if kind == WeaponData.DodgeKind.BLINK else default_alpha


## 회피 중 몸 모양. 순간이동은 납작해지지 않는다.
static func squash(kind: WeaponData.DodgeKind, default_squash: Vector2) -> Vector2:
	return Vector2.ONE if kind == WeaponData.DodgeKind.BLINK else default_squash


## 무기 창에 보여 줄 종류 번역 키.
static func name_key(kind: WeaponData.DodgeKind) -> String:
	match kind:
		WeaponData.DodgeKind.BACKSTEP:
			return "DODGE_BACKSTEP"
		WeaponData.DodgeKind.BLINK:
			return "DODGE_BLINK"
	return "DODGE_ROLL"
