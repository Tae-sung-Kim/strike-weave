class_name DamageCalc
extends RefCounted
# 근접/원거리 공용 대미지 계산(순수 함수). 콤보·타이밍 보너스는 bonus_multiplier로 들어온다.


static func calculate(base_damage: int, skill_multiplier: float, bonus_multiplier: float = 1.0) -> int:
	if base_damage <= 0:
		return 0
	# 배율이 작아도 맞으면 최소 1은 준다.
	return maxi(1, roundi(base_damage * skill_multiplier * bonus_multiplier))
