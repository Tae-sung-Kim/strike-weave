class_name EndlessProgress
extends RefCounted
# 순수 함수: 무기별 무한 모드 진행과 두 모드가 같이 쓰는 첫 클리어 보너스. StageProgress와 같은 entries(세이브 weapon_stages)에 둔다.
# entry 키: endless_best(무한 모드에서 클리어한 가장 높은 단계), endless_top(열린 가장 높은 시작 지점), endless_pick(고른 시작 지점, 0이면 1),
# bonus(첫 클리어 보너스를 받은 가장 높은 단계. 어느 모드에서 깨든 한 번만).


static func best(entries: Dictionary, id: String) -> int:
	return int(entries[id].get("endless_best", 0)) if entries.has(id) else 0


static func top(entries: Dictionary, id: String) -> int:
	return maxi(1, int(entries[id].get("endless_top", 1))) if entries.has(id) else 1


## 열린 시작 지점 목록(1, 1 + every, 1 + 2 × every … top까지).
static func starts(entries: Dictionary, id: String, every: int) -> Array[int]:
	var out: Array[int] = [1]
	if every <= 0:
		return out
	var s: int = 1 + every
	while s <= top(entries, id):
		out.append(s)
		s += every
	return out


## 고른 시작 지점(열린 목록에 없으면 1).
static func selected(entries: Dictionary, id: String, every: int) -> int:
	var pick: int = int(entries[id].get("endless_pick", 0)) if entries.has(id) else 0
	return pick if starts(entries, id, every).has(pick) else 1


## 시작 지점을 열린 목록 안에서 앞뒤로 옮긴다(끝에서 멈춤). 저장은 부르는 쪽.
static func step(entries: Dictionary, id: String, every: int, dir: int) -> void:
	var list: Array[int] = starts(entries, id, every)
	var i: int = clampi(list.find(selected(entries, id, every)) + dir, 0, list.size() - 1)
	StageProgress.ensure(entries, id)
	entries[id]["endless_pick"] = list[i]


## 무한 모드에서 stage를 클리어했다. 최고 기록을 올리고, 보스 단계면 다음 단계를 시작 지점으로 연다. 새 시작 지점이 열렸으면 그 단계, 아니면 0.
static func record_clear(entries: Dictionary, id: String, stage: int, boss: bool) -> int:
	StageProgress.ensure(entries, id)
	entries[id]["endless_best"] = maxi(best(entries, id), stage)
	if boss and stage + 1 > top(entries, id):
		entries[id]["endless_top"] = stage + 1
		return stage + 1
	return 0


## 이 단계의 첫 클리어 보너스를 아직 안 받았나(세이브는 안 바꾼다).
static func bonus_due(entries: Dictionary, id: String, stage: int) -> bool:
	StageProgress.ensure(entries, id)
	return stage > int(entries[id].get("bonus", int(entries[id]["unlocked"]) - 1))


## 첫 클리어 보너스를 받을 수 있으면 받은 것으로 적고 true. 단계 모드의 단계 열기보다 먼저 불러야 한다(키가 없는 옛 항목은 열린 단계 - 1까지 받은 것으로 본다).
static func claim_bonus(entries: Dictionary, id: String, stage: int) -> bool:
	if not bonus_due(entries, id, stage):
		return false
	entries[id]["bonus"] = stage
	return true


## 무한 모드가 열렸나: 단계 모드에서 need단계까지 클리어했다.
static func is_open(entries: Dictionary, id: String, need: int) -> bool:
	return StageProgress.cleared(StageProgress.unlocked(entries, id)) >= need
