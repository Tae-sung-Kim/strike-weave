class_name LifeSteal
extends RefCounted
# 순수 함수: 장신구 흡혈. 스킬 대미지의 일부를 회복하되, 흡혈 합계·한 마리당 회복량과 회복이 쌓이는 속도에 상한이 있다.


## 이번 한 방(적 한 마리)으로 회복할 양. ratio = 장착 흡혈 합계(cap에서 자름), hit_cap = 한 마리당 최대(최대 체력 비율),
## room = 지금 회복할 수 있는 남은 양(refill로 시간에 따라 찬다).
## 올림이라 최소 1(초반 낮은 대미지에도 의미가 있게). 범위 스킬로 여러 마리를 맞히면 마리 수만큼 차지만 room을 넘지 않는다.
static func heal(damage: int, ratio: float, cap: float, max_hp: int, hit_cap: float, room: float) -> int:
	var r: float = clampf(ratio, 0.0, cap)
	if damage <= 0 or r <= 0.0:
		return 0
	var per_hit: int = mini(ceili(damage * r), maxi(1, roundi(max_hp * hit_cap)))
	return mini(per_hit, floori(room))


## 회복할 수 있는 양을 delta초만큼 채운다. 흡혈이 높을수록 빨리 찬다: 초당 최대 체력 × 흡혈 합계 × rate. store초 치까지만 모인다(최소 1).
static func refill(room: float, ratio: float, cap: float, max_hp: int, rate: float, store: float, delta: float) -> float:
	var per_second: float = max_hp * clampf(ratio, 0.0, cap) * rate
	return minf(room + per_second * delta, maxf(1.0, per_second * store))
