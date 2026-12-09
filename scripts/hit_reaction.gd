class_name HitReaction
extends RefCounted
# 순수 함수: 적이 맞았을 때의 반응 계산(찌그러짐 방향, 경직 시간).


## 맞는 방향(dir)으로 납작해지는 크기 배율. 가로로 맞으면 (1-a, 1+a), 세로로 맞으면 (1+a, 1-a). dir이 0이면 원래대로.
static func squash_scale(dir: Vector2, amount: float) -> Vector2:
	if dir == Vector2.ZERO:
		return Vector2.ONE
	return Vector2(1.0 - amount, 1.0 + amount) if absf(dir.x) >= absf(dir.y) else Vector2(1.0 + amount, 1.0 - amount)


## 경직 시간(초) = 기본 × (1 - 저항). 저항 1이면 경직 없음(보스).
static func hitstun(duration: float, resist: float) -> float:
	return maxf(0.0, duration) * (1.0 - clampf(resist, 0.0, 1.0))
