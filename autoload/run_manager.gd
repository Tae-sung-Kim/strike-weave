# 책임: 한 판의 흐름 결정(다음 웨이브, 선택 화면, 보스, 종료)과 판 안 상태(레벨, 경험치, 스킬 칸).
# Arena는 시그널로만 알리고 이 노드가 다음 단계를 정한다. 계산은 LevelUp(순수 함수)이 한다.
extends Node

const RUN: RunData = preload("res://data/waves/run_default.tres")
## 메인 메뉴에서 고르는 모드 목록. 판 시작 때 selected_mode 번째를 쓴다(저장하지 않음).
const MODES: Array[GameMode] = [preload("res://data/modes/normal.tres"), preload("res://data/modes/boss_rush.tres"), preload("res://data/modes/time_attack.tres"), preload("res://data/modes/endless.tres")]
const ARENA_SCENE: String = "res://scenes/arena/arena.tscn"
const MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"

## 판이 끝난 뒤(승리·패배) 결과 화면이 뜰 때까지 기다리는 시간(초). 마지막 순간을 보여 준다.
@export var result_delay: float = 1.0

## 고른 모드(MODES 인덱스). 판 중간에는 안 바뀐다.
var selected_mode: int = 0
var _wave_index: int = 0
## 씬이 다시 시작될 때마다 올린다. 쉬는 중이던 타이머·선택 대기가 새 판에 끼어들지 않게 한다.
var _run_id: int = 0
## 판이 끝나 다시 시작을 기다리는 중. 죽음과 마지막 클리어가 겹쳐도 한 번만 끝낸다.
## 메뉴에 있을 때도 true(판이 없을 때 시간이 흐르거나 끝나지 않게). 아레나가 준비되면 false.
var _ended: bool = true
## 이번 판에 흐른 시간(초). 판 제한 시간(GameMode.run_time_limit)에 쓴다.
var _run_time: float = 0.0
## 레벨업 선택 중(일시정지 메뉴를 열지 않는다).
var _choosing: bool = false
var _menu_paused: bool = false
## 게임 시간(초). 멈춘 동안(일시정지·레벨업) 흐르지 않는다. 콤보 제한 시간이 이걸 쓴다.
var _game_time: float = 0.0
## 지금 방의 속성 지역(문 선택이 없는 모드는 null).
var _zone: RoomZone

var _level: int = 1
var _xp: int = 0
## 쌓아 둔 레벨업 수. 웨이브를 클리어하면 이만큼 고른다.
var _pending: int = 0
var _kills: int = 0
## 판 안 스킬 칸(복사본, null = 빈 칸). 강화는 이 복사본을 고친다.
var _slots: Array[SkillData] = []
## 스킬 id → 강화 횟수.
var _upgrades: Dictionary = {}
## 이번 판 레벨업 카드에 나올 수 있는 스킬(판 시작 때 해금 상태로 정함).
var _pool: Array[SkillData] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 레벨업에 새 스킬을 내지 않을 때 넘기는 빈 후보.
const NO_SKILLS: Array[SkillData] = []
## 이번 판에 줍은 아이템 전부(장착해도 남는다). 판이 끝나면 보관함으로 간다.
var _drops: Array[Resource] = []
## 드랍될 룬: 기본 룬 + 합성으로 해금한 룬.
var _rune_pool: Array[ElementData] = []

var _fade: ScreenFade
var _changing_scene: bool = false

func _ready() -> void:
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
	if _ended:
		return
	_run_time += delta
	var limit: float = mode().run_time_limit
	if limit > 0.0 and _run_time >= limit:
		_end_run(false, true)


## 판 제한 시간이 남은 초. 제한이 없으면 -1.
func run_time_left() -> float:
	var limit: float = mode().run_time_limit
	return -1.0 if limit <= 0.0 else maxf(0.0, limit - _run_time)


func game_time() -> float:
	return _game_time


## 판 진행 중에만(레벨업 선택·판 끝난 뒤 제외) 멈춤을 켜고 끈다.
func _on_pause_requested() -> void:
	if _ended or _choosing or _changing_scene or get_tree().current_scene == null or get_tree().current_scene.scene_file_path != ARENA_SCENE:
		return
	_set_menu_paused(not _menu_paused)


func _set_menu_paused(paused: bool) -> void:
	_menu_paused = paused
	get_tree().paused = paused
	Events.pause_changed.emit(paused)


## 일시정지 메뉴에서 그만둔다: 죽었을 때와 같은 보상을 저장하고 결과 화면 없이 넘어간다.
func _on_run_abandoned(retry: bool) -> void:
	if _ended:
		return
	_ended = true
	_grant_reward(false)
	_go_to(ARENA_SCENE if retry else MENU_SCENE)


func _on_arena_ready() -> void:
	_run_id += 1
	_ended = false
	_run_time = 0.0
	_choosing = false
	_menu_paused = false
	# 선택 화면 중에 씬이 다시 시작돼도 멈춘 채로 시작하지 않게.
	get_tree().paused = false
	_wave_index = 0
	_level = 1
	_xp = 0
	_pending = 0
	_kills = 0
	_upgrades.clear()
	_drops.clear()
	# 조합으로 해금한 스킬도 드랍 풀에 들어간다.
	var all_skills: Array[SkillData] = RUN.skill_pool.duplicate()
	all_skills.append_array(SkillUnlock.fusion_results(RUN.fusions))
	_pool = []
	for s in LoadoutSetup.usable(SkillUnlock.available(all_skills, SaveManager.unlocked_skill_ids()), weapon_type()):
		_pool.append(SkillUpgrade.leveled(s, SaveManager.get_skill_level(s), RUN))
	_rune_pool = RUN.drop_runes.duplicate()
	_rng.randomize()
	_slots = []
	_slots.resize(Player.SKILL_ACTIONS.size())
	# 메인 화면에서 영구 장착한 스킬(룬 포함)로 시작한다. 장착이 하나도 없으면 시작 스킬.
	var equipped: Array[SkillData] = LoadoutSetup.resolve(LoadoutSetup.fit(SaveManager.get_loadout(), _slots.size()),
		LoadoutSetup.all_skills(RUN), LoadoutSetup.all_runes(RUN), SaveManager.unlocked_skill_ids(), weapon_type())
	if equipped.all(func(s: SkillData) -> bool: return s == null):
		equipped = LoadoutSetup.usable(RUN.start_skills, weapon_type())
		if equipped.all(func(s: SkillData) -> bool: return s == null):
			equipped = LoadoutSetup.usable(weapon().start_skills, weapon_type())
	for i in mini(equipped.size(), _slots.size()):
		if equipped[i] != null:
			_slots[i] = SkillUpgrade.leveled(equipped[i], SaveManager.get_skill_level(equipped[i]), RUN)
	Events.skill_slots_changed.emit(_slots)
	Events.bag_changed.emit(_drops)
	_emit_xp()
	# 첫 방의 지역은 무작위(문 선택이 없는 모드는 지역 없음).
	_set_zone(_random_zone())
	_start_wave()


## 지금까지 쌓인 판 보상(승리 보너스 제외).
func pending_reward() -> int:
	return RunReward.total(_kills, _wave_index, false, RUN, mode(), tier(), 0.0)


func _start_wave() -> void:
	Events.reward_changed.emit(pending_reward())
	Events.wave_started.emit(_wave_index, 0 if mode().endless else waves().size(), wave_at(_wave_index))


func _on_enemy_died(data: EnemyData, at: Vector2) -> void:
	if _ended:
		return
	_kills += 1
	Events.reward_changed.emit(pending_reward())
	var result: Array[int] = LevelUp.add_xp(_level, _xp, data.xp, RUN)
	_level = result[0]
	_xp = result[1]
	_pending += result[2]
	_roll_loot(data, at)
	_emit_xp()


## 드랍 판정. 스킬은 조각, 룬은 보관함으로 가므로(판이 끝날 때) 이미 가진 스킬도 나온다.
func _roll_loot(data: EnemyData, at: Vector2) -> void:
	var runes: Array[ElementData] = ZoneBias.rune_pool(_rune_pool, _zone.element, _zone.rune_weight) if _zone != null else _rune_pool
	var item: Resource = Loot.roll(minf(1.0, data.drop_chance * tier().drop_scale), _pool, {}, runes, RUN.rune_drop_ratio, _rng)
	if item != null:
		Events.loot_dropped.emit(item, at)


func _on_loot_picked(item: Resource) -> void:
	if not _ended:
		_drops.append(item)
		Events.bag_changed.emit(_drops)


func _emit_xp() -> void:
	Events.xp_changed.emit(_level, _xp, LevelUp.xp_to_next(_level, RUN))


func _on_wave_cleared(wave_index: int) -> void:
	if _ended or wave_index != _wave_index:
		return
	if is_last_wave(_wave_index):
		_end_run(true)
		return
	var run_id: int = _run_id
	_pending += mode().level_ups_per_wave
	var picked: bool = await _offer_level_ups(run_id)
	if run_id != _run_id:
		return
	if run_id != _run_id:
		return
	Events.player_heal_granted.emit(mode().heal_ratio if mode().heal_ratio >= 0.0 else RUN.heal_ratio)
	# 일시정지 중에는 쉬는 시간도 멈춘다(process_always = false).
	await get_tree().create_timer(RUN.pick_break_time if picked else RUN.wave_break_time, false).timeout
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
	_wave_index += 1
	_start_wave()
	if new_room:
		get_tree().paused = false
		_fade.reveal()
		Events.room_entered.emit(_zone)


## 쌓인 레벨업만큼 게임을 멈추고 고르게 한다. 하나라도 골랐으면 true.
func _offer_level_ups(run_id: int) -> bool:
	var picked: bool = false
	while _pending > 0:
		var choices: Array[LevelUp.Choice] = LevelUp.make_choices(_slots, _upgrades, RUN, _rng, _pool if RUN.level_up_new_skills else NO_SKILLS)
		if choices.is_empty():
			_pending = 0
			break
		_choosing = true
		get_tree().paused = true
		var texts: PackedStringArray = []
		for c in choices:
			texts.append(LevelUp.describe(c, RUN))
		Events.level_up_offered.emit(choices, texts, _slots)
		var picked_args: Array = await Events.level_up_chosen
		if run_id != _run_id:
			return picked
		_choosing = false
		LevelUp.apply(choices[clampi(picked_args[0], 0, choices.size() - 1)], _slots, _upgrades, RUN, picked_args[1])
		_pending -= 1
		picked = true
		Events.skill_slots_changed.emit(_slots)
	get_tree().paused = false
	return picked


## 시간이 끝나면 쉬지 않고 바로 다음 웨이브. 남은 적은 Arena가 그대로 둔다. 마지막 웨이브는 다 잡을 때까지 계속.
## 레벨업은 쌓아 두고 다음 클리어 때 고른다.
func _on_wave_timed_out(wave_index: int) -> void:
	if _ended or wave_index != _wave_index or is_last_wave(_wave_index):
		return
	_wave_index += 1
	_start_wave()


func _on_player_died() -> void:
	_end_run(false)


func _end_run(victory: bool, time_up: bool = false) -> void:
	if _ended:
		return
	_ended = true
	_run_id += 1
	get_tree().paused = false
	Events.run_ended.emit(victory)
	var tier_before: int = SaveManager.get_unlocked_tier()
	var reward: int = _grant_reward(victory)
	# 무한 모드는 전체 웨이브가 없어서 total_waves 자리에 최고 기록을 넣는다.
	var total: int = SaveManager.best_endless_wave() if mode().endless else waves().size()
	var result: Dictionary = {
		"victory": victory, "wave": _wave_index + 1, "total_waves": total, "end_text": "RESULT_TIME_UP" if time_up else mode().end_text,
		"kills": _kills, "level": _level, "reward": reward, "currency": SaveManager.get_currency(),
		"tier": tier_index(), "tier_unlocked": SaveManager.get_unlocked_tier() > tier_before,
		"cleared": waves().size() if victory else _wave_index, "result_format": mode().result_format,
		"time_up": time_up,
		"extra_line": tr("RESULT_TIME") % [floori(_run_time / 60.0), floori(_run_time) % 60] if victory and mode().run_time_limit > 0.0 else "",
	}
	var run_id: int = _run_id
	await get_tree().create_timer(result_delay).timeout
	if run_id != _run_id:
		return
	get_tree().paused = true
	Events.run_result_ready.emit(result)


## 판 보상을 재화에 더하고, 이번 판 드랍을 보관함에 넣고 저장한다. 더한 재화를 돌려준다.
func _grant_reward(victory: bool) -> int:
	# 시간 초과로 넘긴 웨이브도 지나온 것으로 친다. 승리면 마지막(보스) 웨이브까지.
	var cleared: int = waves().size() if victory else _wave_index
	var reward: int = RunReward.total(_kills, cleared, victory, RUN, mode(), tier(), run_time_left())
	if mode().grants_tier:
		SaveManager.record_run_tier(tier_index(), RUN.difficulties.size(), victory)
	if mode().endless:
		SaveManager.record_endless_wave(cleared)
	elif mode().grants_tier and victory:
		SaveManager.unlock_endless()
	SaveManager.add_currency(reward)
	SaveManager.add_drops(_drops)
	if not SaveManager.save():
		push_warning("판 결과 저장 실패: 재화가 다음 실행에 남지 않을 수 있다")
	return reward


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


## 지금 고른 도전 단계 번호와 데이터(없으면 기본값 데이터). Player·Arena가 적 강함에 곱한다.
func tier_index() -> int:
	return Difficulty.clamp_tier(SaveManager.get_selected_tier(), RUN.difficulties.size())


func tier() -> DifficultyData:
	return RUN.difficulties[tier_index()] if not RUN.difficulties.is_empty() else DifficultyData.new()


## 이번 판 데이터(웨이브, 무기 목록 등). Player가 무기 목록을 읽는다.
func run_data() -> RunData:
	return RUN


## 지금 쓰는 무기 종류(세이브에서 고른 무기, 없으면 기본 무기).
func weapon() -> WeaponData:
	return WeaponSelect.pick(RUN.weapons, SaveManager.get_selected_weapon_id(), SaveManager.unlocked_weapon_ids())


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


## 깊이에 따른 적 강함 배율(무한 모드가 아니면 1).
func depth_power(index: int) -> float:
	return EndlessWave.power(index, mode().endless_power_growth) if mode().endless else 1.0


## 이 모드를 메인 화면에서 고를 수 있는가.
func mode_unlocked(index: int) -> bool:
	return not MODES[index].requires_clear or SaveManager.endless_unlocked()


## 이 웨이브의 제한 시간(초, 0이면 없음). 모드가 웨이브 제한을 끄면 0.
func wave_time_limit(wave: WaveData) -> float:
	return wave.time_limit if mode().waves_have_time_limit else 0.0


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
