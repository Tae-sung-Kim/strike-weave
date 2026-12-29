# 책임: 한 판의 흐름 결정(다음 웨이브, 선택 화면, 보스, 종료)과 판 안 상태(스킬 칸).
# Arena는 시그널로만 알리고 이 노드가 다음 단계를 정한다.
extends Node

const RUN: RunData = preload("res://data/waves/run_default.tres")
## 메인 메뉴에서 고르는 모드 목록. 판 시작 때 selected_mode 번째를 쓴다(저장하지 않음).
const MODES: Array[GameMode] = [preload("res://data/modes/stage.tres"), preload("res://data/modes/endless.tres"), preload("res://data/modes/boss_rush.tres")]
const QUEST_COMBO_TABLE: ComboTable = preload("res://data/skills/combo_table.tres")
const ARENA_SCENE: String = "res://scenes/arena/arena.tscn"
const MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"
const Stages = preload("res://scripts/run_stages.gd")

## 판이 끝난 뒤(승리·패배) 결과 화면이 뜰 때까지 기다리는 시간(초). 마지막 순간을 보여 준다.
@export var result_delay: float = 1.0

## 고른 모드(MODES 인덱스). 판 중간에는 안 바뀐다.
var selected_mode: int = 0
## 단계를 깬 뒤의 처리(클리어 창·단계 기록)와 그 상태.
var stages: Stages = Stages.new(self)
## 이번 판의 의뢰.
var quests: RunQuests = RunQuests.new()
var _quest_dialog: QuestDialog = QuestDialog.new()
## 의뢰 고르는 창이 떠 있는 중(다른 화면 전환을 받지 않는다).
var _asking_quest: bool = false
## 연습장에 있나. 웨이브·보상·기록·의뢰가 없고, 업적도 세지 않는다.
var training: bool = false
var _wave_index: int = 0
## 판을 시작한 웨이브(단계 모드는 고른 시작 단계 - 1). 지나온 웨이브 수 = _wave_index - _start_index.
var _start_index: int = 0
## 무한 모드 한 판 상태(다른 모드에서는 비어 있다).
var _endless: EndlessRun = EndlessRun.new()
## 판을 시작할 때 열려 있던 시련 단계(보스 단계를 깨면 판 도중에 열려서, 결과 화면의 "새 시련" 표시에 쓴다).
var _tier_at_start: int = 0
## 씬이 다시 시작될 때마다 올린다. 쉬는 중이던 타이머·선택 대기가 새 판에 끼어들지 않게 한다.
var _run_id: int = 0
## 판이 끝나 다시 시작을 기다리는 중. 죽음과 마지막 클리어가 겹쳐도 한 번만 끝낸다.
## 메뉴에 있을 때도 true(판이 없을 때 시간이 흐르거나 끝나지 않게). 아레나가 준비되면 false.
var _ended: bool = true
## 단계 클리어 창에서 고르는 중(일시정지 메뉴를 열지 않는다).
var _choosing: bool = false
var _menu_paused: bool = false
## 게임 시간(초). 멈춘 동안(일시정지·클리어 창) 흐르지 않는다. 콤보 제한 시간이 이걸 쓴다.
var _game_time: float = 0.0
## 이 판의 기록 장부(깬 단계·클리어 시간·갱신된 기록·신기록).
var _ledger: RunLedger = RunLedger.new()
## 현재 웨이브가 시작된 게임 시각(클리어 시간 계산용).
var _wave_started_at: float = 0.0
## 이 판을 시작한 시각(보스 러시는 판 전체 시간으로 기록한다).
var _run_started_at: float = 0.0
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
	add_child(MouseCursor.new())
	var quest_layer: CanvasLayer = CanvasLayer.new()
	quest_layer.layer = 50
	add_child(quest_layer)
	quest_layer.add_child(_quest_dialog)
	quests.connect_events()
	Events.arena_ready.connect(_on_arena_ready)
	Events.enemy_died.connect(_on_enemy_died)
	Events.loot_picked.connect(_on_loot_picked)
	Events.wave_cleared.connect(stages.on_wave_cleared)
	Events.wave_timed_out.connect(_on_wave_timed_out)
	Events.player_died.connect(_on_player_died)
	Events.run_start_requested.connect(start_run)
	Events.retry_requested.connect(start_run)
	Events.training_requested.connect(start_training)
	Events.main_menu_requested.connect(_go_to.bind(MENU_SCENE))
	Events.pause_requested.connect(_on_pause_requested)
	Events.run_abandoned.connect(_on_run_abandoned)


func _process(delta: float) -> void:
	_game_time += delta


func game_time() -> float:
	return _game_time


## 전투 중 창을 벗어나면(Alt+Tab, 브라우저 탭 전환) 일시정지 메뉴를 연다. 이미 멈춘 화면(메뉴·클리어 창·의뢰 창)은 그대로 둔다(방 전환 암전 중에는 연다).
## 최소화하면 앱 신호만 오고 창 신호는 안 온다(Windows에서 확인). 그래서 둘 다 받는다.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_node_ready() and _can_pause() and not _menu_paused:
		_set_menu_paused(true)
	# 판 도중 창을 닫아도 지금까지 센 의뢰 횟수는 남긴다.
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and quests.quest != null:
		SaveManager.save()


func _on_pause_requested() -> void:
	if _can_pause():
		_set_menu_paused(not _menu_paused)


## 판 진행 중에만(클리어 창·판 끝난 뒤 제외) 멈출 수 있다.
func _can_pause() -> bool:
	var scene: Node = get_tree().current_scene
	return not (_ended or _choosing or _asking_quest or _changing_scene) and scene != null and scene.scene_file_path == ARENA_SCENE


func _set_menu_paused(paused: bool) -> void:
	_menu_paused = paused
	get_tree().paused = paused
	Events.pause_changed.emit(paused)


## 일시정지 메뉴에서 그만둔다: 포기라서 보상이 없다(이번 판에 주운 아이템·재화도 사라진다). 결과 화면 없이 넘어간다.
## 무한 모드는 쓰러진 것과 같이 번 것을 모두 받고 결과 화면을 연다(다시 하기·메인으로는 결과 화면에서).
func _on_run_abandoned(retry: bool) -> void:
	if _ended:
		return
	if training:
		_ended = true
		# 웨이브가 없어 음악이 새로 시작되지 않는다. 멈춤 때 줄인 소리를 여기서 되돌린다.
		Events.pause_changed.emit(false)
		if retry:
			start_training()
		else:
			_go_to(MENU_SCENE)
		return
	if mode().endless:
		_set_menu_paused(false)
		_end_run(false, &"retry" if retry else &"menu")
		return
	_ended = true
	_ledger.remember_stage(mode(), weapon_id())
	_drops.clear()
	# 이미 깬 의뢰 보상은 그만둬도 받는다.
	quests.finish()
	SaveManager.save()
	leave_run(retry)


func _on_arena_ready() -> void:
	_run_id += 1
	_ended = false
	_choosing = false
	_menu_paused = false
	# 선택 화면 중에 씬이 다시 시작돼도 멈춘 채로 시작하지 않게.
	get_tree().paused = false
	if training:
		_drops.clear()
		stages.set_zone(null)
		_slots = RunLoadout.start_slots(RUN, weapon(), Player.SKILL_ACTIONS.size())
		Events.skill_slots_changed.emit(_slots)
		return
	_start_index = stages.begin_stage()
	_wave_index = _start_index
	_tier_at_start = SaveManager.get_unlocked_tier(mode())
	stages.reset()
	_kills = 0
	_endless.reset(mode().endless, _start_index, weapon_id())
	_run_started_at = _game_time
	_ledger.reset()
	_drops.clear()
	_pool = RunLoadout.skill_pool(RUN, weapon_type())
	_rune_pool = RUN.drop_runes.duplicate()
	_rng.randomize()
	_slots = RunLoadout.start_slots(RUN, weapon(), Player.SKILL_ACTIONS.size())
	Events.skill_slots_changed.emit(_slots)
	Events.bag_changed.emit(_drops)
	quests.begin(mode(), RUN)
	# 첫 방의 지역은 무작위(지역을 안 쓰는 모드는 없음).
	stages.set_zone(RunZones.first(mode(), RUN, _rng))
	_start_wave()


## 기록에 남길 클리어 시간: 단계 모드는 그 단계에 걸린 시간, 보스 러시는 판을 시작한 뒤 지금까지 전체 시간.
func clear_time() -> float:
	return _game_time - (_wave_started_at if mode().stage_spec != null else _run_started_at)


## 지금까지 쌓인 판 보상(승리 보너스 제외). just_cleared = 방금 깬 웨이브(아직 다음으로 안 넘어감)도 센다.
func pending_reward(just_cleared: bool = false) -> int:
	return RunReward.total(_kills - stages.banked_kills, _unbanked_waves(just_cleared), false, RUN, mode(), tier(), tier_index(), stages.extra_kills + stages.extra_waves) + stages.stage_bonus


## 아직 받지 않은 지나온 웨이브 수.
func _unbanked_waves(just_cleared: bool = false) -> int:
	return _wave_index - _start_index - stages.banked_waves - _endless.failed + (1 if just_cleared or _endless.pending else 0)


func _start_wave() -> void:
	_endless.pending = false
	_wave_started_at = _game_time
	Events.reward_changed.emit(pending_reward())
	Events.wave_started.emit(_wave_index, 0 if mode().open_ended() else waves().size(), wave_at(_wave_index))


func _on_enemy_died(data: EnemyData, at: Vector2) -> void:
	if _ended:
		return
	_kills += 1
	stages.count_kill()
	Events.reward_changed.emit(pending_reward())
	_roll_loot(data, at)


## 드랍 판정(RunLoot). 단계가 있는 모드는 무기 강화에 비해 낮은 단계면 덜 나오고, 장신구 수치 상한이 단계를 따른다.
func _roll_loot(data: EnemyData, at: Vector2) -> void:
	var staged: bool = mode().stage_spec != null
	var scale: float = Loot.stage_scale(SaveManager.get_weapon_level(weapon()), weapon().bonus_levels, _wave_index + 1, RUN) if staged else 1.0
	var cap: float = Loot.accessory_cap(_wave_index + 1, RUN) if staged else 1.0
	RunLoot.roll(data, at, mode(), tier(), tier_index(), stages.zone, RUN, _pool, _rune_pool, _rng, scale, cap)

func _on_loot_picked(item: Resource) -> void:
	if not _ended:
		_drops.append(item)
		Events.bag_changed.emit(_drops)


## 시간이 끝나면 쉬지 않고 바로 다음 웨이브. 남은 적은 Arena가 그대로 둔다. 마지막 웨이브는 다 잡을 때까지 계속.
func _on_wave_timed_out(wave_index: int) -> void:
	if _ended or wave_index != _wave_index or is_last_wave(_wave_index):
		return
	# 단계 모드·무한 모드는 넘긴 단계의 보상이 없다. 보스 러시는 지나온 웨이브로 센다.
	if mode().stage_spec != null:
		_endless.failed += 1
	else:
		stages.count_wave()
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
	var quest_result: Dictionary = quests.finish()
	var reward: int = _grant_reward(victory)
	if after == &"":
		Achievements.record_run(mode(), victory, tier_index(), clear_time(), _kills, _wave_index)
	# 무한 모드 업적은 나가기도 센다(판이 끝난 것). 결과 화면 보유 재화에 업적 재화가 들어가게 result 전에.
	if mode().endless:
		Achievements.record_endless(_start_index + 1, _endless.best, _kills, after == &"" and _wave_index == 0)
	var result: Dictionary = RunSettlement.result(victory, _wave_index, waves().size(), _kills, reward, tier_index(), tier_before, mode())
	if mode().stage_spec != null:
		result["cleared"] = _wave_index + 1
		result["total_waves"] = SaveManager.unlocked_stage(weapon_id())
	if mode().endless:
		# 기록판: 한 판 = 클리어한 가장 높은 단계 + 판 전체 시간(같은 단계면 빠른 판이 남는다).
		RunSettlement.record(mode(), weapon_id(), 0, _endless.best, _game_time - _run_started_at, _kills, false)
		LeaderboardScore.submit(mode(), weapon_id(), 0, _endless.best, _endless.best - _start_index, _game_time - _run_started_at)
		_endless.fill_result(result, weapon_id(), _game_time - _run_started_at, drops, after)
	_ledger.fill_result(result, mode())
	result["quest"] = quest_result
	var run_id: int = _run_id
	await get_tree().create_timer(result_delay).timeout
	if run_id != _run_id:
		return
	get_tree().paused = true
	Events.run_result_ready.emit(result)


## 판 보상을 재화에 더하고, 이번 판 드랍을 보관함에 넣고 저장한다. 더한 재화를 돌려준다.
func _grant_reward(victory: bool, just_cleared: bool = false) -> int:
	RunLoot.settle_shard_pity(_drops, RUN)
	if stages.bonus_stage > 0:
		EndlessProgress.claim_bonus(SaveManager.data["weapon_stages"], weapon_id(), stages.bonus_stage)
		stages.bonus_stage = 0
	# 승리면 마지막(보스) 웨이브까지.
	return RunSettlement.grant(_kills - stages.banked_kills, waves().size() if victory else _unbanked_waves(just_cleared), victory, RUN, mode(), tier(), tier_index(), _drops, stages.stage_bonus, stages.extra_kills + stages.extra_waves)


## 판을 떠난다: 다시 하기면 새 판, 아니면 메인으로.
func leave_run(retry: bool) -> void:
	if retry:
		start_run()
	else:
		_go_to(MENU_SCENE)


## 새 판을 시작한다. 새 의뢰가 있으면 먼저 고르게 한다(게임을 멈춘 채 지금 화면 위에 창).
func start_run() -> void:
	if _changing_scene or _asking_quest:
		return
	var scene: Node = get_tree().current_scene
	var from_menu: bool = scene != null and scene.scene_file_path == MENU_SCENE
	# 고른 의뢰는 이어 간다. 건너뛴 것만 메인에서 시작할 때 다시 묻는다.
	if from_menu:
		quests.forget_skip()
	var focus: Control = get_viewport().gui_get_focus_owner()
	if not await ask_quest(stages.begin_stage() + 1, from_menu):
		get_tree().paused = false
		if is_instance_valid(focus):
			focus.grab_focus()
		return
	training = false
	_go_to(ARENA_SCENE)


## 연습장으로 간다(허수아비는 Arena가 놓는다).
func start_training() -> void:
	if _changing_scene or _asking_quest:
		return
	training = true
	_go_to(ARENA_SCENE)


## 새 의뢰가 있으면 게임을 멈추고 고르게 한다(멈춤은 부르는 쪽이 푼다). stage = 곧 시작할 단계. 고르지 않고 돌아갔으면 false.
func ask_quest(stage: int, can_go_back: bool) -> bool:
	var slots: Array[SkillData] = RunLoadout.start_slots(RUN, weapon(), Player.SKILL_ACTIONS.size())
	if not quests.prepare(mode(), slots, RunLoadout.skill_pool(RUN, weapon_type()), RUN, QUEST_COMBO_TABLE, stage):
		return true
	_asking_quest = true
	get_tree().paused = true
	_quest_dialog.open(quests.offers(), RUN, can_go_back)
	var pick: String = await _quest_dialog.chosen
	_asking_quest = false
	if pick == QuestDialog.BACK:
		return false
	quests.choose(pick)
	return true


## 검게 덮은 뒤 씬을 바꾸고 다시 걷어 낸다. 덮는 동안 다시 불러도(버튼 연타) 한 번만 바꾼다.
func _go_to(scene_path: String) -> void:
	if _changing_scene or _asking_quest:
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
	if wave.is_boss_wave and GameMode.rule_on(mode().boss_time_from, tier_index()) and wave != mode().waves.back():
		return mode().boss_time_limit if wave.time_limit <= 0.0 else minf(wave.time_limit, mode().boss_time_limit)
	return wave.time_limit


## 지금 방의 속성 지역(없으면 null).
func zone() -> RoomZone:
	return stages.zone


## 지금 쓰는 무기 id 문자열(단계 진행의 키).
func weapon_id() -> String:
	return String(weapon().id)
