class_name RunSettlement
extends RefCounted
# 판이 끝났을 때의 정산: 보상·기록·보관함 저장, 결과 화면에 넘길 값. RunManager가 부른다.


## 판 보상을 재화에 더하고, 이번 판 드랍을 보관함에 넣고 저장한다. 더한 재화를 돌려준다.
## cleared = 지나온 웨이브 수(시간 초과로 넘긴 웨이브도 센다. 승리면 마지막 웨이브까지).
static func grant(kills: int, cleared: int, victory: bool, run: RunData, mode: GameMode, tier: DifficultyData, tier_index: int, drops: Array[Resource], bonus: int = 0, extra: float = 0.0) -> int:
	var reward: int = RunReward.total(kills, cleared, victory, run, mode, tier, tier_index, extra) + bonus
	# 자기 단계를 가진 모드(보스 러시 각성)는 판을 이기면 다음 단계가 열린다.
	if mode.tier_count > 0:
		SaveManager.record_run_tier(tier_index, mode.tier_count, victory, mode)
	elif mode.grants_tier:
		SaveManager.record_run_tier(tier_index, run.difficulties.size(), victory)
	SaveManager.add_currency(reward)
	SaveManager.add_drops(drops)
	if not SaveManager.save():
		push_warning("판 결과 저장 실패: 재화가 다음 실행에 남지 않을 수 있다")
	return reward

## cleared = 깬 단계(또는 보스 수), clear_time = 그 단계를 깨는 데 걸린 시간(초). 돌려주는 값: changed = 기록이 새로 생기거나 갱신됨, new_best = 이전 기록이 있던 모드에서 더 높은 단계를 처음 깼거나 같은 단계를 더 빨리 깸.
## 단계를 깰 때마다 그 단계 기록을 남기고 저장한다. 전체 목록(모드)과 무기별 목록(모드#무기) 둘 다에서 같은 단계 줄은 가장 빠른 기록으로만 갱신한다.
static func record(mode: GameMode, weapon_id: String, tier_index: int, cleared: int, clear_time: float, kills: int, victory: bool) -> Dictionary:
	var none: Dictionary = {"changed": false, "new_best": false}
	if cleared <= 0:
		return none
	var before: Array = SaveManager.records(mode.display_name)
	var entry: Dictionary = RunRecords.make(weapon_id, tier_index, cleared, clear_time, kills, victory, Time.get_datetime_string_from_system(false, true).left(16))
	var overall: Dictionary = SaveManager.add_record(mode.display_name, entry)
	var by_weapon: Dictionary = SaveManager.add_record(RunRecords.weapon_key(mode.display_name, weapon_id), entry)
	if (overall["changed"] or by_weapon["changed"]) and not SaveManager.save():
		push_warning("판 기록 저장 실패")
	# 보스 러시를 끝까지 깨면 리더보드 점수(무한 모드는 RunManager가 판 끝에 따로 낸다).
	if victory and mode.tier_count > 0:
		LeaderboardScore.submit(mode, weapon_id, tier_index, cleared, cleared, clear_time)
	var higher: bool = before.is_empty() or cleared > before[0]["progress"]
	return {"changed": overall["changed"] or by_weapon["changed"], "new_best": overall["changed"] and not before.is_empty() and (overall["replaced"] or higher)}


## 결과 화면 값. tier_before = 정산 전 해금 단계(해금 여부 비교용).
static func result(victory: bool, wave_index: int, total_waves: int, kills: int, reward: int, tier_index: int, tier_before: int, mode: GameMode) -> Dictionary:
	var cleared: int = total_waves if victory else wave_index
	return {
		"victory": victory, "wave": wave_index + 1, "total_waves": total_waves,
		"end_text": mode.end_text,
		"kills": kills, "reward": reward, "currency": SaveManager.get_currency(),
		"tier": tier_index, "tier_unlocked": SaveManager.get_unlocked_tier(mode) > tier_before,
		"cleared": cleared, "result_format": mode.result_format,
	}
