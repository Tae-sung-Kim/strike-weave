class_name RunZones
extends RefCounted
# 책임: 판 안 방 지역 고르기(지역을 쓰는 모드인가, 첫 방).


## 이 모드가 지역 방을 쓰나(무작위 지역 모드이고 지역 데이터가 있을 때).
static func used(mode: GameMode, run: RunData) -> bool:
	return mode.random_zone and not run.zones.is_empty()


## 첫 방의 지역: 지역 방을 쓰면 무작위, 아니면 없음(null).
static func first(mode: GameMode, run: RunData, rng: RandomNumberGenerator) -> RoomZone:
	return run.zones[rng.randi() % run.zones.size()] if used(mode, run) else null
