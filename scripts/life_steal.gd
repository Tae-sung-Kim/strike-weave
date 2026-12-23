class_name LifeSteal
extends RefCounted
# 순수 함수: 장신구 흡혈. 스킬 대미지의 일부를 회복하되, 흡혈 합계와 1초 회복량에 상한이 있다.


## 이번 한 방으로 회복할 양. ratio = 장착 흡혈 합계(cap에서 자름), used = 이번 1초 동안 이미 회복한 양, per_second = 1초 상한(최대 체력 비율).
## 맞힐 때마다 올림이라 최소 1(초반 낮은 대미지에도 의미가 있게), 1초 상한을 넘지 않는다.
static func heal(damage: int, ratio: float, cap: float, max_hp: int, used: int, per_second: float) -> int:
	var r: float = clampf(ratio, 0.0, cap)
	if damage <= 0 or r <= 0.0:
		return 0
	var room: int = maxi(0, floori(max_hp * per_second) - used)
	return mini(ceili(damage * r), room)
