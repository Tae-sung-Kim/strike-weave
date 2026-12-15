class_name RunSettlement
extends RefCounted
# 판이 끝났을 때의 정산: 보상·기록·보관함 저장, 결과 화면에 넘길 값. RunManager가 부른다.


## 판 보상을 재화에 더하고, 이번 판 드랍을 보관함에 넣고 저장한다. 더한 재화를 돌려준다.
## cleared = 지나온 웨이브 수(시간 초과로 넘긴 웨이브도 센다. 승리면 마지막 웨이브까지).
static func grant(kills: int, cleared: int, victory: bool, run: RunData, mode: GameMode, tier: DifficultyData, tier_index: int, drops: Array[Resource], bonus: int = 0) -> int:
	var reward: int = RunReward.total(kills, cleared, victory, run, mode, tier) + bonus
	if mode.grants_tier:
		SaveManager.record_run_tier(tier_index, run.difficulties.size(), victory)
	SaveManager.add_currency(reward)
	SaveManager.add_drops(drops)
	if not SaveManager.save():
		push_warning("판 결과 저장 실패: 재화가 다음 실행에 남지 않을 수 있다")
	return reward


## 판 기록을 남기고 저장한다. 전체 목록(모드)과 무기별 목록(모드#무기) 둘 다에 넣고, 결과(result)에 new_best(전체에서 이전 기록이 있었고 이번이 1등)를 넣는다.
## cleared = 마지막으로 깬 단계(또는 보스 수), clear_time = 그 단계를 깨는 데 걸린 시간(초). 한 단계도 못 깬 판(cleared 0)은 기록하지 않는다.
static func record(result: Dictionary, mode: GameMode, weapon_id: String, tier_index: int, cleared: int, clear_time: float) -> void:
	result["new_best"] = false
	if cleared <= 0:
		return
	var before: Array = SaveManager.records(mode.display_name)
	var entry: Dictionary = RunRecords.make(weapon_id, tier_index, cleared, clear_time, result["kills"], result["victory"], Time.get_date_string_from_system())
	var rank: int = SaveManager.add_record(mode.display_name, entry)
	var weapon_rank: int = SaveManager.add_record(RunRecords.weapon_key(mode.display_name, weapon_id), entry)
	result["new_best"] = rank == 0 and not before.is_empty()
	if (rank >= 0 or weapon_rank >= 0) and not SaveManager.save():
		push_warning("판 기록 저장 실패")


## 결과 화면 값. tier_before = 정산 전 해금 단계(해금 여부 비교용).
static func result(victory: bool, wave_index: int, total_waves: int, kills: int, reward: int, tier_index: int, tier_before: int, mode: GameMode) -> Dictionary:
	var cleared: int = total_waves if victory else wave_index
	return {
		"victory": victory, "wave": wave_index + 1, "total_waves": total_waves,
		"end_text": mode.end_text,
		"kills": kills, "reward": reward, "currency": SaveManager.get_currency(),
		"tier": tier_index, "tier_unlocked": SaveManager.get_unlocked_tier() > tier_before,
		"cleared": cleared, "result_format": mode.result_format,
	}
