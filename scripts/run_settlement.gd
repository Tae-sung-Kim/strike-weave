class_name RunSettlement
extends RefCounted
# 판이 끝났을 때의 정산: 보상·기록·보관함 저장, 결과 화면에 넘길 값. RunManager가 부른다.


## 판 보상을 재화에 더하고, 이번 판 드랍을 보관함에 넣고 저장한다. 더한 재화를 돌려준다.
## cleared = 지나온 웨이브 수(시간 초과로 넘긴 웨이브도 센다. 승리면 마지막 웨이브까지).
static func grant(kills: int, cleared: int, victory: bool, run: RunData, mode: GameMode, tier: DifficultyData, tier_index: int, time_left: float, drops: Array[Resource], bonus: int = 0) -> int:
	var reward: int = RunReward.total(kills, cleared, victory, run, mode, tier, time_left) + bonus
	if mode.grants_tier:
		SaveManager.record_run_tier(tier_index, run.difficulties.size(), victory)
	if mode.endless:
		SaveManager.record_endless_wave(cleared)
	elif mode.grants_tier and victory:
		SaveManager.unlock_endless()
	SaveManager.add_currency(reward)
	SaveManager.add_drops(drops)
	if not SaveManager.save():
		push_warning("판 결과 저장 실패: 재화가 다음 실행에 남지 않을 수 있다")
	return reward


## 결과 화면 값. tier_before = 정산 전 해금 단계(해금 여부 비교용).
static func result(victory: bool, time_up: bool, wave_index: int, total_waves: int, kills: int, level: int, reward: int, tier_index: int, tier_before: int, mode: GameMode, run_time: float) -> Dictionary:
	var cleared: int = total_waves if victory else wave_index
	return {
		"victory": victory, "wave": wave_index + 1, "total_waves": SaveManager.best_endless_wave() if mode.endless else total_waves,
		"end_text": "RESULT_TIME_UP" if time_up else mode.end_text,
		"kills": kills, "level": level, "reward": reward, "currency": SaveManager.get_currency(),
		"tier": tier_index, "tier_unlocked": SaveManager.get_unlocked_tier() > tier_before,
		"cleared": cleared, "result_format": mode.result_format, "time_up": time_up,
		"extra_line": TranslationServer.translate("RESULT_TIME") % [floori(run_time / 60.0), floori(run_time) % 60] if victory and mode.run_time_limit > 0.0 else "",
	}
