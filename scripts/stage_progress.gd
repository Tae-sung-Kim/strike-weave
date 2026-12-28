class_name StageProgress
extends RefCounted
# 순수 함수: 무기별 단계 진행. entries = {무기id: {"unlocked": 열린 마지막 단계(1~), "selected": 고른 시작 단계(0이면 열린 마지막)}}.


## 처음 쓰는 무기의 시작 단계: 가장 깊이 열린 무기 단계의 3분의 1(최소 1, 2026-12-16 사용자 결정).
static func initial(entries: Dictionary) -> int:
	var deepest: int = 1
	for id in entries:
		deepest = maxi(deepest, int(entries[id].get("unlocked", 1)))
	return maxi(1, deepest / 3)


static func unlocked(entries: Dictionary, id: String) -> int:
	return int(entries[id].get("unlocked", 1)) if entries.has(id) else initial(entries)


## 클리어한 단계 수(열린 단계 - 1).
static func cleared(unlocked_stage: int) -> int:
	return maxi(0, unlocked_stage - 1)


## 고른 시작 단계(1~열린 단계).
static func selected(entries: Dictionary, id: String) -> int:
	var top: int = unlocked(entries, id)
	var pick: int = int(entries[id].get("selected", 0)) if entries.has(id) else 0
	return top if pick <= 0 else clampi(pick, 1, top)


## 항목이 없으면 시작 단계로 만든다.
static func ensure(entries: Dictionary, id: String) -> void:
	if not entries.has(id):
		var start: int = initial(entries)
		entries[id] = {"unlocked": start, "selected": 0, "bonus": start - 1}


static func select(entries: Dictionary, id: String, stage: int) -> void:
	ensure(entries, id)
	entries[id]["selected"] = clampi(stage, 1, entries[id]["unlocked"])


## 단계를 클리어했다고 기록한다. 열린 마지막 단계를 처음 깼으면 다음 단계를 열고 true(시간 초과로 건너뛴 뒤 더 높은 단계를 깬 것은 안 센다).
static func record_clear(entries: Dictionary, id: String, stage: int) -> bool:
	ensure(entries, id)
	var top: int = entries[id]["unlocked"]
	if stage != top:
		return false
	entries[id]["unlocked"] = stage + 1
	if int(entries[id].get("selected", 0)) >= top:
		entries[id]["selected"] = 0
	return true


## 모든 무기 중 가장 많이 클리어한 단계 수(기록판용).
static func best_cleared(entries: Dictionary) -> int:
	var best: int = 0
	for id in entries:
		best = maxi(best, cleared(int(entries[id].get("unlocked", 1))))
	return best
