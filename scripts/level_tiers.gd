class_name LevelTiers
extends RefCounted
# 책임: 무기 강화 단계를 "장식 단계(0~9)"로 바꾼다. 무기 겉모습(WeaponVisual)의 단계 숫자와 같은 표를 쓴다.

## 장식이 한 단계씩 늘어나는 강화 레벨(2·4·6·8·10·12·15·18·20).
const STEPS: Array[int] = [2, 4, 6, 8, 10, 12, 15, 18, 20]


## level 이상인 STEPS 항목 개수(0~STEPS.size()).
static func step(level: int) -> int:
	var count: int = 0
	for s in STEPS:
		if level >= s:
			count += 1
	return count
