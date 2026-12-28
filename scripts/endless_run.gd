class_name EndlessRun
extends RefCounted
# 책임: 무한 모드 한 판의 상태(클리어한 가장 높은 단계, 시간 초과로 넘긴 단계, 쉬는 중 보류된 단계 보상, 새 시작 지점)와 결과 화면 값. RunManager가 하나를 들고 판마다 reset한다.

## 시간 초과로 넘긴 단계 수(단계 보상 없음). 단계 모드도 쓴다.
var failed: int = 0
## 이번 판에 클리어한 가장 높은 단계. 체크포인트(11·21…)에서 시작하면 그 앞 단계까지 깬 것으로 친다.
var best: int = 0
## 방금 깬 단계가 아직 다음 단계로 안 넘어감(쉬는 동안 끝나도 그 단계 보상을 받게).
var pending: bool = false
## 판 시작 때 최고 기록, 이번 판에 새로 열린 시작 지점(0이면 없음).
var best_before: int = 0
var new_start: int = 0


func reset(endless: bool, start_index: int, weapon_id: String) -> void:
	failed = 0
	pending = false
	new_start = 0
	best = start_index if endless else 0
	best_before = EndlessProgress.best(SaveManager.data["weapon_stages"], weapon_id)


## 단계를 다 잡아 클리어했을 때: 기록을 남기고, 보스였으면 다음 시작 지점을 연다. 저장한다.
func record_clear(weapon_id: String, stage: int, boss: bool) -> void:
	best = stage
	pending = true
	var opened: int = EndlessProgress.record_clear(SaveManager.data["weapon_stages"], weapon_id, stage, boss)
	if opened > 0:
		new_start = opened
		Events.checkpoint_opened.emit(opened)
	SaveManager.save()


## 결과 화면 값을 채운다. after = 나가기로 끝났으면 고른 곳(&"retry"·&"menu").
func fill_result(result: Dictionary, weapon_id: String, run_time: float, drops: Array[Resource], after: StringName) -> void:
	result["cleared"] = best
	result["total_waves"] = EndlessProgress.best(SaveManager.data["weapon_stages"], weapon_id)
	result["endless"] = true
	result["endless_new_best"] = best > best_before
	result["run_time"] = run_time
	result["new_start"] = new_start
	result["drops"] = drops
	result["after"] = after
