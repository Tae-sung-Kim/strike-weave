class_name RunZones
extends RefCounted
# 책임: 판 안 방 지역 고르기(첫 방, 문 선택이 없는 모드의 다음 방). 문 선택 창(판 멈춤·대기)은 RunManager에 둔다.


## 이 모드가 지역 방을 쓰나(문 선택 또는 무작위 지역, 지역 데이터가 있을 때).
static func used(mode: GameMode, run: RunData) -> bool:
	return (mode.door_choice or mode.random_zone) and not run.zones.is_empty()


## 첫 방의 지역: 지역 방을 쓰면 무작위, 아니면 없음(null).
static func first(mode: GameMode, run: RunData, rng: RandomNumberGenerator) -> RoomZone:
	return run.zones[rng.randi() % run.zones.size()] if used(mode, run) else null
