# 책임: 웨이브(단계)를 깬 뒤의 처리 — 클리어 창·다음 방 전환, 단계 기록과 첫 클리어 보너스, 깬 단계 보상 미리 받기, 방의 속성 지역.
# 판 전체 흐름(시작·끝·일시정지·씬 전환·킬 집계)은 RunManager가 정한다. RunManager.stages로 쓴다.
# 판 상태(_wave_index·_kills 등)는 RunManager가 가지고 여기서는 manager(m)를 통해 읽고 쓴다(SaveTx와 같은 방식).
extends RefCounted

var m: Node

## 이번 판에서 처음 깬 단계의 보너스 합.
var stage_bonus: int = 0
## 보너스를 쌓은 가장 높은 단계(0 = 없음). 세이브의 받음 표시는 재화를 줄 때(_grant_reward) 함께 쓴다(도중에 창을 닫아도 보너스가 남게).
var bonus_stage: int = 0
## 단계 모드에서 "다음 단계"를 고를 때 그때까지 번 것을 바로 받는다. 이미 받은 처치·웨이브 수(그만두면 그 뒤 것만 잃는다).
var banked_kills: int = 0
var banked_waves: int = 0
## 아직 안 받은 높은 단계 추가 보상(RunReward.stage_extra의 합): 처치 몫, 단계 몫.
var extra_kills: float = 0.0
var extra_waves: float = 0.0
## 지금 방의 속성 지역(지역을 안 쓰는 모드는 null).
var zone: RoomZone


func _init(manager: Node) -> void:
	m = manager


## 새 판을 시작할 때(지역은 set_zone으로 따로 정한다).
func reset() -> void:
	stage_bonus = 0
	bonus_stage = 0
	banked_kills = 0
	banked_waves = 0
	extra_kills = 0.0
	extra_waves = 0.0


func set_zone(new_zone: RoomZone) -> void:
	zone = new_zone
	Events.zone_changed.emit(new_zone)


## 지금 단계에서 적을 하나 잡았다 / 지금 단계를 지나왔다(다음으로 넘어가기 전에 부른다).
func count_kill() -> void:
	extra_kills += RunReward.stage_extra(m.RUN.reward_per_kill, m._wave_index + 1, m.mode().stage_spec)


func count_wave() -> void:
	extra_waves += RunReward.stage_extra(m.RUN.reward_per_wave * m.mode().loot_scale, m._wave_index + 1, m.mode().stage_spec)


## 판을 시작할 웨이브 번호(0부터). 단계 모드는 이 무기의 고른 시작 단계 - 1, 그 밖에는 0.
func begin_stage() -> int:
	if m.mode().stage_spec == null:
		return 0
	SaveManager.begin_weapon_stage(m.weapon_id())
	if m.mode().endless:
		return EndlessProgress.selected(SaveManager.data["weapon_stages"], m.weapon_id(), m.mode().stage_spec.boss_every) - 1
	return SaveManager.selected_stage(m.weapon_id()) - 1


## 웨이브를 깼을 때: 기록 → (판 끝이면 종료) → 클리어 창 → 쉬는 시간 → 다음 방 지역 → 다음 웨이브.
func on_wave_cleared(wave_index: int) -> void:
	if m._ended or wave_index != m._wave_index:
		return
	var mode: GameMode = m.mode()
	count_wave()
	# 무한 모드는 단계별 시간 기록을 남기지 않는다(기록은 클리어한 가장 높은 단계).
	if mode.endless:
		m._ledger.last_cleared = m._wave_index + 1
	else:
		m._ledger.clear(mode, m.weapon_id(), m.tier_index(), m._wave_index + 1, m.clear_time(), m._kills, m.is_last_wave(m._wave_index))
	record_stage_clear()
	# 방금 깬 웨이브 보상까지 바로 보여 준다(그만둬도 이만큼 받는다).
	Events.reward_changed.emit(m.pending_reward(true))
	if m.is_last_wave(m._wave_index):
		m._end_run(true)
		return
	var run_id: int = m._run_id
	var choice: StringName = await _offer_stage_clear(run_id) if clear_window() else &"next"
	if run_id != m._run_id:
		return
	if choice != &"next":
		_leave_cleared_stage(choice == &"retry")
		return
	if clear_window():
		_bank_cleared_stage()
	# 의뢰를 깼으면(또는 취소했으면) 보상을 받고 다음 단계·보스 전에 새로 고른다(모든 모드).
	if not m.quests.is_running():
		m.quests.pay()
		await m.ask_quest(wave_index + 2, false)
		if run_id != m._run_id:
			return
		m.get_tree().paused = false
		m.quests.begin(mode, m.RUN)
	# 무한 모드: 단계 사이 회복은 없고, 보스를 잡으면 전부 회복하고 조금 길게 쉰다.
	var boss_cleared: bool = mode.endless and StageGen.is_boss(wave_index + 1, mode.stage_spec)
	if boss_cleared:
		Events.player_heal_granted.emit(1.0)
	# 높은 각성(no_heal_from)부터는 웨이브 사이 회복이 없다.
	if not GameMode.rule_on(mode.no_heal_from, m.tier_index()):
		Events.player_heal_granted.emit(mode.heal_ratio if mode.heal_ratio >= 0.0 else m.RUN.heal_ratio)
	# 일시정지 중에는 쉬는 시간도 멈춘다(process_always = false).
	await m.get_tree().create_timer(mode.boss_break if boss_cleared else m.RUN.wave_break_time, false).timeout
	if run_id != m._run_id:
		return
	var new_room: bool = _next_zone()
	# 지역이 바뀌는 방 전환은 암전으로 맵 교체를 가린다(시간 초과로 넘어갈 때는 그대로 바로).
	if new_room:
		m.get_tree().paused = true
		await m._fade.cover()
		if run_id != m._run_id:
			return
	# 같은 웨이브의 클리어가 겹쳐 처리돼도 웨이브가 건너뛰지 않게 더하지 않고 값으로 정한다.
	m._wave_index = wave_index + 1
	m._start_wave()
	if new_room:
		# 어두워지는 동안 Esc로 메뉴를 열었으면 멈춘 채로 둔다.
		m.get_tree().paused = m._menu_paused
		m._fade.reveal()
		Events.room_entered.emit(zone)


## 단계를 깬 뒤 클리어 창(다음·다시·메인)을 여는가: 단계 모드만(무한 모드는 바로 이어진다).
func clear_window() -> bool:
	return m.mode().stage_spec != null and not m.mode().endless


## 단계를 깬 직후 클리어 시간·기록을 보여 주고 다음 단계·다시 도전·메인으로를 고르게 한다(게임이 멈춘 채 기다린다). 판이 바뀌었으면 &"stale".
func _offer_stage_clear(run_id: int) -> StringName:
	m._choosing = true
	m.get_tree().paused = true
	var ledger: RunLedger = m._ledger
	# 깬 의뢰의 보상도 이 창에 같이 보인다(지급은 고른 뒤 pay).
	var quest: Dictionary = {}
	var quest_gold: int = 0
	var drops: Array[Resource] = m._drops.duplicate()
	if m.quests.quest != null and m.quests.done:
		quest = {"label": RunQuests.label_of(m.quests.quest, m.quests.from_stage)}
		quest_gold = RunQuests.currency_of(m.quests.reward)
		if quest_gold == 0:
			drops.append(RunQuests.find_reward(m.quests.reward, m.RUN))
	Events.stage_clear_offered.emit({"stage": ledger.last_cleared, "time": ledger.last_clear_time, "best": ledger.best_time(m.mode(), m.weapon_id()), "new_record": ledger.last_hit.get("changed", false), "reward": m.pending_reward(true) + quest_gold, "quest": quest, "quest_reward": quest_gold, "kill_reward": RunReward.total(m._kills - banked_kills, 0, false, m.RUN, m.mode(), m.tier(), m.tier_index(), extra_kills), "first_bonus": stage_bonus, "currency": SaveManager.get_currency(), "drops": drops})
	var choice: StringName = await Events.stage_clear_chosen
	if run_id != m._run_id:
		return &"stale"
	m._choosing = false
	m.get_tree().paused = false
	return choice


## 단계를 깬 뒤 판을 끝낸다(지금까지 번 보상은 정산된다). 다시 도전이면 이 단계를 시작 단계로 두고 새로 시작, 아니면 다음 단계를 골라 두고 메인으로.
func _leave_cleared_stage(retry: bool) -> void:
	if m._ended:
		return
	m._ended = true
	SaveManager.set_selected_stage(m.weapon_id(), m._ledger.last_cleared if retry else m._ledger.last_cleared + 1)
	# 방금 깬 단계도 지나온 웨이브로 센다(아직 다음 웨이브로 안 넘어갔으므로).
	m._wave_index += 1
	m.quests.finish()
	m._grant_reward(false)
	Achievements.record_run(m.mode(), false, m.tier_index(), m.clear_time(), m._kills, m._wave_index)
	m.leave_run(retry)


## 단계를 깨고 "다음 단계"로 갈 때: 지금까지 번 재화·아이템을 바로 받는다. 다음 단계에서 그만두면 그 단계 것만 잃는다.
func _bank_cleared_stage() -> void:
	m.quests.pay()
	m._grant_reward(false, true)
	banked_kills = m._kills
	banked_waves += m._unbanked_waves(true)
	extra_kills = 0.0
	extra_waves = 0.0
	stage_bonus = 0
	m._drops.clear()
	Events.bag_changed.emit(m._drops)
	Events.reward_changed.emit(m.pending_reward(true))


## 다음 방(보스 방 제외)의 속성 지역을 지금과 다른 것으로 뽑는다. 지역이 바뀌는 방이면 true.
func _next_zone() -> bool:
	var mode: GameMode = m.mode()
	if not RunZones.used(mode, m.RUN) or RunWaves.wave_at(mode, m.RUN, m._wave_index + 1).is_boss_wave:
		return false
	set_zone(RoomPick.next_zone(m.RUN.zones, zone, m._rng))
	return true


## 단계 모드에서 단계를 모두 잡아 클리어했을 때: 열린 마지막 단계를 처음 깼으면 다음 단계를 열고 첫 클리어 보너스를 쌓는다.
## 시간 초과로 넘어간 단계는 여기로 오지 않아 열리지 않는다.
func record_stage_clear() -> void:
	var spec: StageSpec = m.mode().stage_spec
	if spec == null:
		return
	var stage: int = m._wave_index + 1
	var entries: Dictionary = SaveManager.data["weapon_stages"]
	# 첫 클리어 보너스는 두 모드가 같이 쓴다(어느 쪽에서 깨든 한 번). 단계 열기보다 먼저 판정한다.
	# 단계 모드에서 시간 초과로 건너뛰어 간 단계(아직 안 열림)는 보너스도 없다. 받으면 건너뛴 단계의 보너스를 잃는다.
	var reached: bool = m.mode().endless or stage <= SaveManager.unlocked_stage(m.weapon_id())
	if reached and stage > bonus_stage and EndlessProgress.bonus_due(entries, m.weapon_id(), stage):
		stage_bonus += StageGen.first_clear_bonus(stage, spec)
		bonus_stage = stage
	if m.mode().endless:
		m._endless.record_clear(m.weapon_id(), stage, StageGen.is_boss(stage, spec))
		return
	if not SaveManager.record_stage_clear(m.weapon_id(), stage):
		SaveManager.save()
	# 보스 단계를 깨면 지금 고른 시련이 가장 높은 열린 시련일 때 다음 시련이 열린다(건너뛰어 간 단계는 제외).
	if reached and StageGen.is_boss(stage, spec):
		SaveManager.record_run_tier(m.tier_index(), m.RUN.difficulties.size(), true)
		SaveManager.save()
