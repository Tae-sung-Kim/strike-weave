class_name Difficulty
extends RefCounted
# 순수 함수: 도전 단계 규칙. 단계 번호는 0부터, 목록 크기가 count.


static func clamp_tier(tier: int, count: int) -> int:
	return clampi(tier, 0, maxi(0, count - 1))


## 판이 끝난 뒤 열린 최고 단계. 승리로 가장 높은 열린 단계를 깼을 때만 다음이 열린다(목록 끝을 넘지 않음).
static func unlocked_after(unlocked: int, played: int, count: int, victory: bool) -> int:
	if victory and played >= unlocked:
		return clamp_tier(played + 1, count)
	return clamp_tier(unlocked, count)
