# 책임: 한 판의 흐름 결정(다음 웨이브, 선택 화면, 보스, 종료)과 판 안 상태(스킬 칸).
# Arena는 시그널로만 알리고 이 노드가 다음 단계를 정한다.
extends Node

const RUN: RunData = preload("res://data/waves/run_default.tres")
## 메인 메뉴에서 고르는 모드 목록. 판 시작 때 selected_mode 번째를 쓴다(저장하지 않음).
const MODES: Array[GameMode] = [preload("res://data/modes/stage.tres"), preload("res://data/modes/endless.tres"), preload("res://data/modes/boss_rush.tres")]
const ARENA_SCENE: String = "res://scenes/arena/arena.tscn"
const MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
## 고유 속성 스킬 조각 실패 보정 키(세이브 upgrade_fails).
const ELEMENT_SHARD_KEY: String = "drop:element"

## 판이 끝난 뒤(승리·패배) 결과 화면이 뜰 때까지 기다리는 시간(초). 마지막 순간을 보여 준다.
@export var result_delay: float = 1.0

## 고른 모드(MODES 인덱스). 판 중간에는 안 바뀐다.
var selected_mode: int = 0
var _wave_index: int = 0
## 판을 시작한 웨이브(단계 모드는 고른 시작 단계 - 1). 지나온 웨이브 수 = _wave_index - _start_index.
var _start_index: int = 0
## 이번 판에서 처음 깬 단계의 보너스 합.
var _stage_bonus: int = 0
## 단계 모드에서 "다음 단계"를 고를 때 그때까지 번 것을 바로 받는다. 이미 받은 처치·웨이브 수(그만두면 그 뒤 것만 잃는다).
var _banked_kills: int = 0
var _banked_waves: int = 0
## 무한 모드: 시간 초과로 넘긴 단계 수(단계 보상 없음), 이번 판에 클리어한 가장 높은 단계.
var _failed_waves: int = 0
var _run_best: int = 0
## 무한 모드: 방금 깬 단계가 아직 다음 단계로 안 넘어감(쉬는 동안 끝나도 그 단계 보상을 받게).
var _cleared_pending: bool = false
## 무한 모드 결과 화면용: 판 시작 때 최고 기록, 이번 판에 새로 열린 시작 지점(0이면 없음).
var _endless_best_before: int = 0
var _new_start: int = 0
## 판을 시작할 때 열려 있던 시련 단계(보스 단계를 깨면 판 도중에 열려서, 결과 화면의 "새 시련" 표시에 쓴다).
var _tier_at_start: int = 0
## 씬이 다시 시작될 때마다 올린다. 쉬는 중이던 타이머·선택 대기가 새 판에 끼어들지 않게 한다.
var _run_id: int = 0
## 판이 끝나 다시 시작을 기다리는 중. 죽음과 마지막 클리어가 겹쳐도 한 번만 끝낸다.
## 메뉴에 있을 때도 true(판이 없을 때 시간이 흐르거나 끝나지 않게). 아레나가 준비되면 false.
var _ended: bool = true
## 문 선택 중(일시정지 메뉴를 열지 않는다).
var _choosing: bool = false
var _menu_paused: bool = false
## 게임 시간(초). 멈춘 동안(일시정지·문 선택) 흐르지 않는다. 콤보 제한 시간이 이걸 쓴다.
var _game_time: float = 0.0
## 이 판의 기록 장부(깬 단계·클리어 시간·갱신된 기록·신기록).
var _ledger: RunLedger = RunLedger.new()
## 현재 웨이브가 시작된 게임 시각(클리어 시간 계산용).
var _wave_started_at: float = 0.0
## 이 판을 시작한 시각(보스 러시는 판 전체 시간으로 기록한다).
var _run_started_at: float = 0.0
## 지금 방의 속성 지역(문 선택이 없는 모드는 null).
var _zone: RoomZone

var _kills: int = 0
## 판 안 스킬 칸(복사본, null = 빈 칸).
var _slots: Array[SkillData] = []
## 이번 판 드랍으로 나올 수 있는 스킬(판 시작 때 해금 상태로 정함).
var _pool: Array[SkillData] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 이번 판에 줍은 아이템 전부(장착해도 남는다). 판이 끝나면 보관함으로 간다.
var _drops: Array[Resource] = []
## 드랍될 룬: 기본 룬 + 합성으로 해금한 룬.
var _rune_pool: Array[ElementData] = []

var _fade: ScreenFade
var _changing_scene: bool = false

func _ready() -> void:
	PadMenuInput.ensure()
	_fade = ScreenFade.new()
	add_child(_fade)
	add_child(ZoneBanner.new())
	Events.arena_ready.connect(_on_arena_ready)
	Events.enemy_died.connect(_on_enemy_died)
	Events.loot_picked.connect(_on_loot_picked)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.wave_timed_out.connect(_on_wave_timed_out)
	Events.player_died.connect(_on_player_died)
	Events.run_start_requested.connect(_go_to.bind(ARENA_SCENE))
	Events.retry_requested.connect(_go_to.bind(ARENA_SCENE))
	Events.main_menu_requested.connect(_go_to.bind(MENU_SCENE))
	Events.pause_requested.connect(_on_pause_requested)
	Events.run_abandoned.connect(_on_run_abandoned)


func _process(delta: float) -> void:
	_game_time += delta


func game_time() -> float:
	return _game_time


## 판 진행 중에만(문 선택·판 끝난 뒤 제외) 멈춤을 켜고 끈다.
func _on_pause_requested() -> void:
	if _ended or _choosing or _changing_scene or get_tree().current_scene == null or get_tree().current_scene.scene_file_path != ARENA_SCENE:
		return
	_set_menu_paused(not _menu_paused)


func _set_menu_paused(paused: bool) -> void:
	_menu_paused = paused
	get_tree().paused = paused
	Events.pause_changed.emit(paused)


## 일시정지 메뉴에서 그만둔다: 포기라서 보상이 없다(이번 판에 주운 아이템·재화도 사라진다). 결과 화면 없이 넘어간다.
## 무한 모드는 쓰러진 것과 같이 번 것을 모두 받고 결과 화면을 연다(다시 하기·메인으로는 결과 화면에서).
func _on_run_abandoned(retry: bool) -> void:
	if _ended:
		return
	if mode().endless:
		_set_menu_paused(false)
		_end_run(false, &"retry" if retry else &"menu")
		return
	_ended = true
	_ledger.remember_stage(mode(), weapon_id())
	_drops.clear()
	_go_to(ARENA_SCENE if retry else MENU_SCENE)


func _on_arena_ready() -> void:
	_run_id += 1
	_ended = false
	_choosing = false
	_menu_paused = false
	# 선택 화면 중에 씬이 다시 시작돼도 멈춘 채로 시작하지 않게.
	get_tree().paused = false
	_start_index = _begin_stage()
	_wave_index = _start_index
	_tier_at_start = SaveManager.get_unlocked_tier(mode())
	_stage_bonus = 0
	_kills = 0
	_banked_kills = 0
	_banked_waves = 0
	_failed_waves = 0
	_run_best = 0
	_cleared_pending = false
	_new_start = 0
	# 체크포인트(11·21…)에서 시작하면 그 앞 단계까지는 깬 것으로 친다(11단계에서 쓰러지면 10단계 기록).
	_run_best = _start_index if mode().endless else 0
	_endless_best_before = EndlessProgress.best(SaveManager.data["weapon_stages"], weapon_id())
	_run_started_at = _game_time
	_ledger.reset()
	_drops.clear()
	_pool = RunLoadout.skill_pool(RUN, weapon_type())
	_rune_pool = RUN.drop_runes.duplicate()
	_rng.randomize()
	_slots = RunLoadout.start_slots(RUN, weapon(), Player.SKILL_ACTIONS.size())
	Events.skill_slots_changed.emit(_slots)
	Events.bag_changed.emit(_drops)
	# 첫 방의 지역은 무작위(문 선택이 없는 모드는 지역 없음).
	_set_zone(_random_zone())
	_start_wave()


## 기록에 남길 클리어 시간: 단계 모드는 그 단계에 걸린 시간, 보스 러시는 판을 시작한 뒤 지금까지 전체 시간.
func clear_time() -> float:
	return _game_time - (_wave_started_at if mode().stage_spec != null else _run_started_at)


## 지금까지 쌓인 판 보상(승리 보너스 제외). just_cleared = 방금 깬 웨이브(아직 다음으로 안 넘어감)도 센다.
func pending_reward(just_cleared: bool = false) -> int:
	return RunReward.total(_kills - _banked_kills, _unbanked_waves(just_cleared), false, RUN, mode(), tier(), tier_index()) + _stage_bonus


## 아직 받지 않은 지나온 웨이브 수.
func _unbanked_waves(just_cleared: bool = false) -> int:
	return _wave_index - _start_index - _banked_waves - _failed_waves + (1 if just_cleared or _cleared_pending else 0)


func _start_wave() -> void:
	_cleared_pending = false
	_wave_started_at = _game_time
	Events.reward_changed.emit(pending_reward())
	Events.wave_started.emit(_wave_index, 0 if mode().open_ended() else waves().size(), wave_at(_wave_index))


func _on_enemy_died(data: EnemyData, at: Vector2) -> void:
	if _ended:
		return
	_kills += 1
	Events.reward_changed.emit(pending_reward())
	_roll_loot(data, at)


## 드랍 판정. 스킬은 조각, 룬·장신구는 보관함으로 가므로(판이 끝날 때) 이미 가진 것도 나온다.
func _roll_loot(data: EnemyData, at: Vector2) -> void:
	var runes: Array[ElementData] = ZoneBias.rune_pool(_rune_pool, _zone.element, _zone.rune_weight) if _zone != null else _rune_pool
	var normal: Array[AccessoryData] = Loot.accessories_of(RUN.accessories, false)
	var item: Resource = Loot.roll(minf(1.0, data.drop_chance * tier().drop_scale * mode().loot_scale), _pool, runes, RUN.rune_drop_ratio, _rng, normal, RUN.accessory_drop_ratio)
	# 단계 모드의 보스는 장신구를 반드시 떨어뜨린다.
	if data.is_boss and mode().stage_spec != null:
		item = Loot.pick_accessory(normal, _rng)
	# 보스 러시의 보스는 낮은 확률로 보스 전리품(한 판 확률을 보스 수로 나눠 굴린다).
	if data.is_boss and mode().boss_trophies and _rng.randf() < Loot.per_try(mode().trophy_run_chance(tier_index()), mode().waves.size()):
		item = Loot.pick_accessory(Loot.accessories_of(RUN.accessories, true), _rng)
	# 보스 전리품 스킬 조각(장신구가 안 나왔을 때만 따로 굴린다).
	elif data.is_boss and mode().boss_trophies and not RUN.trophy_skills.is_empty() and _rng.randf() < Loot.per_try(mode().shard_run_chance(tier_index()), mode().waves.size()):
		item = RUN.trophy_skills[_rng.randi_range(0, RUN.trophy_skills.size() - 1)]
	if item != null:
		Events.loot_dropped.emit(item, at)
	if data.is_boss:
		_roll_element_shard(at)


## 고유 속성 스킬 조각(보스마다, 두 모드 모두). 못 나오면 다음 확률이 조금 오른다(세이브에 남는 실패 보정).
func _roll_element_shard(at: Vector2) -> void:
	var m: GameMode = mode()
	var ids: Array = SaveManager.unlocked_skill_ids()
	var shards: Dictionary = SaveManager.data["stash"]["shards"]
	# 나올 게 없으면 굴리지 않는다(실패 보정이 헛되이 쌓이지 않게).
	if m.element_shard_chance <= 0.0 or Loot.shard_candidates(RUN.element_skills, ids, shards).is_empty():
		return
	var bonus: float = Pity.bonus(SaveManager.tx.fail_streak(ELEMENT_SHARD_KEY), m.element_shard_pity_step, m.element_shard_pity_cap)
	var shard: SkillData = Loot.element_shard(RUN.element_skills, ids, shards, Pity.apply(m.element_shard_chance, bonus), _rng)
	# 실패 보정은 받을 때(판 정산) 초기화한다. 떨어진 조각을 못 받고 그만두면 보정이 남는다.
	if shard == null:
		SaveManager.tx.record_attempt(ELEMENT_SHARD_KEY, false)
	if shard != null:
		Events.loot_dropped.emit(shard, at + Vector2(14, 0))


func _on_loot_picked(item: Resource) -> void:
	if not _ended:
		_drops.append(item)
		Events.bag_changed.emit(_drops)


func _on_wave_cleared(wave_index: int) -> void:
	if _ended or wave_index != _wave_index:
		return
	# 무한 모드는 단계별 시간 기록을 남기지 않는다(기록은 클리어한 가장 높은 단계).
	if mode().endless:
		_ledger.last_cleared = _wave_index + 1
	else:
		_ledger.clear(mode(), weapon_id(), tier_index(), _wave_index + 1, clear_time(), _kills, is_last_wave(_wave_index))
	_record_stage_clear()
	# 방금 깬 웨이브 보상까지 바로 보여 준다(그만둬도 이만큼 받는다).
	Events.reward_changed.emit(pending_reward(true))
	if is_last_wave(_wave_index):
		_end_run(true)
		return
	var run_id: int = _run_id
	var choice: StringName = await _offer_stage_clear(run_id) if _clear_window() else &"next"
	if run_id != _run_id:
		return
	if choice != &"next":
		_leave_cleared_stage(choice == &"retry")
		return
	if _clear_window():
		_bank_cleared_stage()
	# 무한 모드: 단계 사이 회복은 없고, 보스를 잡으면 전부 회복하고 조금 길게 쉰다.
	var boss_cleared: bool = mode().endless and StageGen.is_boss(wave_index + 1, mode().stage_spec)
	if boss_cleared:
		Events.player_heal_granted.emit(1.0)
	# 높은 각성(no_heal_from)부터는 웨이브 사이 회복이 없다.
	if not GameMode.rule_on(mode().no_heal_from, tier_index()):
		Events.player_heal_granted.emit(mode().heal_ratio if mode().heal_ratio >= 0.0 else RUN.heal_ratio)
	# 일시정지 중에는 쉬는 시간도 멈춘다(process_always = false).
	await get_tree().create_timer(mode().boss_break if boss_cleared else RUN.wave_break_time, false).timeout
	if run_id != _run_id:
		return
	# 쉬고 난 뒤에 문을 고르게 해서, 고르면 바로 다음 방이 시작된다.
	var new_room: bool = await _offer_doors(run_id)
	if run_id != _run_id:
		return
	# 지역이 바뀌는 방 전환은 암전으로 맵 교체를 가린다(시간 초과로 넘어갈 때는 그대로 바로).
	if new_room:
		get_tree().paused = true
		await _fade.cover()
		if run_id != _run_id:
			return
	# 같은 웨이브의 클리어가 겹쳐 처리돼도 웨이브가 건너뛰지 않게 더하지 않고 값으로 정한다.
	_wave_index = wave_index + 1
	_start_wave()
	if new_room:
		get_tree().paused = false
		_fade.reveal()
		Events.room_entered.emit(_zone)


## 단계를 깬 뒤 클리어 창(다음·다시·메인)을 여는가: 단계 모드만(무한 모드는 바로 이어진다).
func _clear_window() -> bool:
	return mode().stage_spec != null and not mode().endless


## 단계를 깬 직후 클리어 시간·기록을 보여 주고 다음 단계·다시 도전·메인으로를 고르게 한다(게임이 멈춘 채 기다린다). 판이 바뀌었으면 &"stale".
func _offer_stage_clear(run_id: int) -> StringName:
	_choosing = true
	get_tree().paused = true
	Events.stage_clear_offered.emit({"stage": _ledger.last_cleared, "time": _ledger.last_clear_time, "best": _ledger.best_time(mode(), weapon_id()), "new_record": _ledger.last_hit.get("changed", false), "reward": pending_reward(true), "kill_reward": RunReward.total(_kills - _banked_kills, 0, false, RUN, mode(), tier(), tier_index()), "first_bonus": _stage_bonus, "currency": SaveManager.get_currency(), "drops": _drops.duplicate()})
	var choice: StringName = await Events.stage_clear_chosen
	if run_id != _run_id:
		return &"stale"
	_choosing = false
	get_tree().paused = false
	return choice


## 단계를 깬 뒤 판을 끝낸다(지금까지 번 보상은 정산된다). 다시 도전이면 이 단계를 시작 단계로 두고 새로 시작, 아니면 다음 단계를 골라 두고 메인으로.
func _leave_cleared_stage(retry: bool) -> void:
	if _ended:
		return
	_ended = true
	SaveManager.set_selected_stage(weapon_id(), _ledger.last_cleared if retry else _ledger.last_cleared + 1)
	# 방금 깬 단계도 지나온 웨이브로 센다(아직 다음 웨이브로 안 넘어갔으므로).
	_wave_index += 1
	_grant_reward(false)
	Achievements.record_run(mode(), false, tier_index(), clear_time(), _kills, _wave_index)
	_go_to(ARENA_SCENE if retry else MENU_SCENE)



## 시간이 끝나면 쉬지 않고 바로 다음 웨이브. 남은 적은 Arena가 그대로 둔다. 마지막 웨이브는 다 잡을 때까지 계속.
func _on_wave_timed_out(wave_index: int) -> void:
	if _ended or wave_index != _wave_index or is_last_wave(_wave_index):
		return
	if mode().endless:
		_failed_waves += 1
	_wave_index += 1
	_start_wave()


func _on_player_died() -> void:
	_end_run(false)


## after = 무한 모드에서 일시정지로 나갈 때 고른 곳(&"retry"·&"menu"). 일반 판 수·업적에는 안 세고(무한 모드 업적은 센다), 결과 화면은 확인 단추 하나로 그곳에 간다.
func _end_run(victory: bool, after: StringName = &"") -> void:
	if _ended:
		return
	_ended = true
	_run_id += 1
	get_tree().paused = false
	Events.run_ended.emit(victory)
	_ledger.remember_stage(mode(), weapon_id())
	var tier_before: int = _tier_at_start
	var drops: Array[Resource] = _drops.duplicate()
	var reward: int = _grant_reward(victory)
	if after == &"":
		Achievements.record_run(mode(), victory, tier_index(), clear_time(), _kills, _wave_index)
	# 무한 모드 업적은 나가기도 센다(판이 끝난 것). 결과 화면 보유 재화에 업적 재화가 들어가게 result 전에.
	if mode().endless:
		Achievements.record_endless(_start_index + 1, _run_best, _kills, after == &"" and _wave_index == 0)
	var result: Dictionary = RunSettlement.result(victory, _wave_index, waves().size(), _kills, reward, tier_index(), tier_before, mode())
	if mode().stage_spec != null:
		result["cleared"] = _wave_index + 1
		result["total_waves"] = SaveManager.unlocked_stage(weapon_id())
	if mode().endless:
		result["cleared"] = _run_best
		result["total_waves"] = EndlessProgress.best(SaveManager.data["weapon_stages"], weapon_id())
		result["endless"] = true
		result["endless_new_best"] = _run_best > _endless_best_before
		# 기록판: 한 판 = 클리어한 가장 높은 단계 + 판 전체 시간(같은 단계면 빠른 판이 남는다).
		RunSettlement.record(mode(), weapon_id(), 0, _run_best, _game_time - _run_started_at, _kills, false)
		result["run_time"] = _game_time - _run_started_at
		result["new_start"] = _new_start
		result["drops"] = drops
		result["after"] = after
	_ledger.fill_result(result, mode())
	var run_id: int = _run_id
	await get_tree().create_timer(result_delay).timeout
	if run_id != _run_id:
		return
	get_tree().paused = true
	Events.run_result_ready.emit(result)


## 판 보상을 재화에 더하고, 이번 판 드랍을 보관함에 넣고 저장한다. 더한 재화를 돌려준다.
func _grant_reward(victory: bool, just_cleared: bool = false) -> int:
	for item in _drops:
		if item is SkillData and RUN.element_skills.has(item):
			SaveManager.tx.record_attempt(ELEMENT_SHARD_KEY, true)
			break
	# 시간 초과로 넘긴 웨이브도 지나온 것으로 친다. 승리면 마지막(보스) 웨이브까지.
	return RunSettlement.grant(_kills - _banked_kills, waves().size() if victory else _unbanked_waves(just_cleared), victory, RUN, mode(), tier(), tier_index(), _drops, _stage_bonus)


## 단계를 깨고 "다음 단계"로 갈 때: 지금까지 번 재화·아이템을 바로 받는다. 다음 단계에서 그만두면 그 단계 것만 잃는다.
func _bank_cleared_stage() -> void:
	_grant_reward(false, true)
	_banked_kills = _kills
	_banked_waves = _wave_index - _start_index + 1
	_stage_bonus = 0
	_drops.clear()
	Events.bag_changed.emit(_drops)
	Events.reward_changed.emit(pending_reward(true))


## 검게 덮은 뒤 씬을 바꾸고 다시 걷어 낸다. 덮는 동안 다시 불러도(버튼 연타) 한 번만 바꾼다.
func _go_to(scene_path: String) -> void:
	if _changing_scene:
		return
	_changing_scene = true
	# 쉬던 타이머·선택 대기가 새 씬에 끼어들지 않게.
	_run_id += 1
	_menu_paused = false
	# 덮는 동안은 멈춤 상태 그대로 둔다(결과 화면 뒤 전투가 다시 움직이지 않게).
	await _fade.cover()
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)
	# 씬 교체는 프레임 끝에 일어난다. 새 씬이 들어온 뒤에 다시 받는다(그 사이 연타·Esc 무시).
	await get_tree().process_frame
	_changing_scene = false
	_fade.reveal()


## 지금 고른 시련(난이도) 단계 번호와 데이터(없으면 기본값 데이터). Player·Arena가 적 강함에 곱한다.
func tier_index() -> int:
	if mode().endless:
		return 0
	return Difficulty.clamp_tier(SaveManager.get_selected_tier(mode()), tier_count())


## 고른 모드의 단계 수(모드가 따로 정하지 않으면 난이도 목록 크기).
func tier_count() -> int:
	return mode().tier_count if mode().tier_count > 0 else RUN.difficulties.size()


## 난이도 데이터(보상·드랍·추가 적 등). 각성처럼 단계가 목록보다 많으면 마지막 것(적 강함은 GameMode.power_bonus가 단계로 정한다).
func tier() -> DifficultyData:
	return RUN.difficulties[mini(tier_index(), RUN.difficulties.size() - 1)] if not RUN.difficulties.is_empty() else DifficultyData.new()


## 이번 판 데이터(웨이브, 무기 목록 등). Player가 무기 목록을 읽는다.
func run_data() -> RunData:
	return RUN


## 지금 쓰는 무기 종류(세이브에서 고른 무기, 없으면 기본 무기).
func weapon() -> WeaponData:
	return WeaponSelect.pick(RUN.weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())


## 지금 입는 외형 부위 목록(성별·머리·장식, 그 뒤에 장착한 장신구 도형. 세이브에서 고른 것, 없으면 각 부위 첫 항목).
func look() -> Array[LookData]:
	# 세이브를 손으로 고쳐 안 연 외형을 골라 놓았거나 성별이 안 맞는 외형(옛 세이브)이면 그 부위는 기본(첫 항목)을 입는다.
	var selected: Dictionary = LookSelect.fit_gender(RUN.looks, SaveManager.get_selected_look())
	for look in RUN.looks:
		if not Achievements.look_unlocked(look) and selected.get(LookSelect.KEYS[look.slot], "") == String(look.id):
			selected[LookSelect.KEYS[look.slot]] = ""
	var parts: Array[LookData] = LookSelect.parts(RUN.looks, selected)
	parts.append_array(AccessoryBonus.looks(RUN.accessories, SaveManager.get_accessory_items(), SaveManager.get_equipped_accessories()))
	return parts


func weapon_type() -> WeaponData.WeaponType:
	return weapon().weapon_type


func mode() -> GameMode:
	return MODES[clampi(selected_mode, 0, MODES.size() - 1)]


## 이번 판 웨이브 목록(RunWaves).
func waves() -> Array[WaveData]:
	return RunWaves.list(mode(), RUN)


## index번째 웨이브. 무한 모드는 그때그때 만든다(보스 제외한 일반 웨이브를 순환).
func wave_at(index: int) -> WaveData:
	return RunWaves.wave_at(mode(), RUN, index)


## 이 웨이브를 클리어하면 판이 이기고 끝나는가(무한 모드는 없음).
func is_last_wave(index: int) -> bool:
	return RunWaves.is_last(mode(), RUN, index)


## 단계에 따른 적 강함 배율(단계 모드가 아니면 1).
func depth_power(index: int) -> float:
	if mode().stage_spec != null:
		return StageGen.power(index + 1, mode().stage_spec)
	return 1.0

## 이 웨이브의 제한 시간(초, 0이면 없음).
func wave_time_limit(wave: WaveData) -> float:
	# 무한 모드의 보스 단계는 시간 초과 없이 보스를 잡아야 넘어간다.
	if mode().endless and wave.is_boss_wave:
		return 0.0
	# 높은 각성(boss_time_from): 마지막이 아닌 보스 웨이브에 제한 시간(넘기면 다음 보스가 합류).
	if wave.is_boss_wave and GameMode.rule_on(mode().boss_time_from, tier_index()) and wave != mode().waves[-1]:
		return mode().boss_time_limit if wave.time_limit <= 0.0 else minf(wave.time_limit, mode().boss_time_limit)
	return wave.time_limit


## 다음 방(보스 방 제외)의 속성 지역을 정한다: 문 선택 모드면 고르게 하고(게임 멈춤), 무작위 모드면 지금과 다른 지역을 뽑는다.
func _offer_doors(run_id: int) -> bool:
	if not (mode().door_choice or mode().random_zone) or RUN.zones.is_empty() or RunWaves.wave_at(mode(), RUN, _wave_index + 1).is_boss_wave:
		return false
	if not mode().door_choice:
		_set_zone(RoomPick.next_zone(RUN.zones, _zone, _rng))
		return true
	var options: Array[RoomZone] = RoomPick.options(RUN.zones, RUN.door_count, _rng)
	if options.size() < 2:
		_set_zone(options[0] if options.size() == 1 else null)
		return options.size() == 1
	_choosing = true
	get_tree().paused = true
	Events.door_offered.emit(options)
	var index: int = await Events.door_chosen
	if run_id != _run_id:
		return false
	_choosing = false
	get_tree().paused = false
	_set_zone(options[clampi(index, 0, options.size() - 1)])
	return true


## 지금 방의 속성 지역(없으면 null).
func zone() -> RoomZone:
	return _zone


func _set_zone(zone: RoomZone) -> void:
	_zone = zone
	Events.zone_changed.emit(zone)


## 첫 방의 지역: 문 선택·무작위 지역 모드면 무작위, 아니면 없음.
func _random_zone() -> RoomZone:
	if not (mode().door_choice or mode().random_zone) or RUN.zones.is_empty():
		return null
	return RUN.zones[_rng.randi() % RUN.zones.size()]


## 지금 쓰는 무기 id 문자열(단계 진행의 키).
func weapon_id() -> String:
	return String(weapon().id)


## 판을 시작할 웨이브 번호(0부터). 단계 모드는 이 무기의 고른 시작 단계 - 1, 그 밖에는 0.
func _begin_stage() -> int:
	if mode().stage_spec == null:
		return 0
	SaveManager.begin_weapon_stage(weapon_id())
	if mode().endless:
		return EndlessProgress.selected(SaveManager.data["weapon_stages"], weapon_id(), mode().stage_spec.boss_every) - 1
	return SaveManager.selected_stage(weapon_id()) - 1


## 단계 모드에서 단계를 모두 잡아 클리어했을 때: 열린 마지막 단계를 처음 깼으면 다음 단계를 열고 첫 클리어 보너스를 쌓는다.
## 시간 초과로 넘어간 단계는 여기로 오지 않아 열리지 않는다.
func _record_stage_clear() -> void:
	var spec: StageSpec = mode().stage_spec
	if spec == null:
		return
	var stage: int = _wave_index + 1
	var entries: Dictionary = SaveManager.data["weapon_stages"]
	# 첫 클리어 보너스는 두 모드가 같이 쓴다(어느 쪽에서 깨든 한 번). 단계 열기보다 먼저 판정한다.
	if EndlessProgress.claim_bonus(entries, weapon_id(), stage):
		_stage_bonus += StageGen.first_clear_bonus(stage, spec)
	if mode().endless:
		_run_best = stage
		_cleared_pending = true
		var opened: int = EndlessProgress.record_clear(entries, weapon_id(), stage, StageGen.is_boss(stage, spec))
		if opened > 0:
			_new_start = opened
			Events.checkpoint_opened.emit(opened)
		SaveManager.save()
		return
	if not SaveManager.record_stage_clear(weapon_id(), stage):
		SaveManager.save()
	# 보스 단계를 깨면 지금 고른 시련이 가장 높은 열린 시련일 때 다음 시련이 열린다.
	if StageGen.is_boss(stage, spec):
		SaveManager.record_run_tier(tier_index(), RUN.difficulties.size(), true)
		SaveManager.save()
