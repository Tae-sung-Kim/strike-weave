class_name RunLedger
extends RefCounted
# 책임: 한 판 동안의 기록 장부. 깬 단계와 클리어 시간, 이 판에서 새로 생기거나 갱신된 단계 기록, 신기록 여부, 다음 시작 단계.
# RunManager가 단계를 깰 때마다 부르고, 끝나면 결과 창에 넘길 값을 채운다. 노드·시간 함수를 쓰지 않는다(세이브는 RunSettlement·SaveManager를 통해).

## 마지막으로 깬 단계(웨이브 번호+1, 0 = 아직 못 깸)와 그 단계를 깨는 데 걸린 시간.
var last_cleared: int = 0
var last_clear_time: float = RunRecords.UNKNOWN_TIME
## 이 판에서 새로 생기거나 갱신된 단계 기록들 [단계, 시간]과 신기록 여부.
var record_hits: Array = []
var new_best: bool = false
## 방금 깬 단계의 기록 결과({changed, new_best}).
var last_hit: Dictionary = {}


func reset() -> void:
	last_cleared = 0
	last_clear_time = RunRecords.UNKNOWN_TIME
	record_hits = []
	new_best = false
	last_hit = {}


## 단계(stage)를 clear_time초에 깼다고 장부에 적고 기록판에 남긴다(저장 포함).
func clear(mode: GameMode, weapon_id: String, tier_index: int, stage: int, clear_time: float, kills: int, victory: bool) -> void:
	last_cleared = stage
	last_clear_time = clear_time
	last_hit = RunSettlement.record(mode, weapon_id, tier_index, stage, clear_time, kills, victory)
	if last_hit["changed"]:
		record_hits.append([stage, clear_time])
	new_best = new_best or last_hit["new_best"]


## 방금 깬 단계의 이 무기 최고 시간(기록판 값, 없으면 이번 시간).
func best_time(mode: GameMode, weapon_id: String) -> float:
	var best: float = last_clear_time
	for entry: Dictionary in SaveManager.records(RunRecords.weapon_key(mode.display_name, weapon_id)):
		if entry["progress"] == last_cleared:
			best = entry["time"]
	return best


## 판이 끝나면 다음에 시작할 단계를 마지막으로 깬 단계의 다음 단계로 정해 둔다(열린 단계까지). 단계 모드가 아니거나 한 단계도 못 깼으면 그대로. 저장은 뒤따르는 보상 정산이 한다.
func remember_stage(mode: GameMode, weapon_id: String) -> void:
	if mode.stage_spec != null and not mode.endless and last_cleared > 0:
		SaveManager.set_selected_stage(weapon_id, last_cleared + 1)


## 결과 창에 넘길 기록 값을 result에 채운다.
func fill_result(result: Dictionary, mode: GameMode) -> void:
	result["new_best"] = new_best
	result["record_hits"] = record_hits.duplicate()
	result["record_unit"] = "RECORD_UNIT_STAGE" if mode.stage_spec != null else "RECORD_UNIT_BOSS"
	result["last_clear"] = [last_cleared, last_clear_time]
