class_name DamageCalc
extends RefCounted
# 근접/원거리 공용 대미지 계산(순수 함수). 콤보·타이밍 보너스는 bonus_multiplier로 들어온다.


static func calculate(base_damage: int, skill_multiplier: float, bonus_multiplier: float = 1.0) -> int:
	if base_damage <= 0:
		return 0
	# 배율이 작아도 맞으면 최소 1은 준다.
	return maxi(1, roundi(base_damage * skill_multiplier * bonus_multiplier))


## 적 공격력 배율. 적 강함(체력 배율)이 1을 넘은 만큼의 growth 비율만 오른다: 내 체력은 거의 안 늘어서 같이 오르면 한 방에 죽는다.
static func enemy_attack_power(strength: float, growth: float) -> float:
	return 1.0 + (strength - 1.0) * growth
