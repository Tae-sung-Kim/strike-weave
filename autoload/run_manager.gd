# 책임: 한 판의 흐름 결정(다음 웨이브, 선택 화면, 보스, 종료)과 판 안 상태(레벨, 경험치, 스킬 칸).
# Arena는 시그널로만 알리고 이 노드가 다음 단계를 정한다. 계산은 LevelUp(순수 함수)이 한다.
extends Node

const RUN: RunData = preload("res://data/waves/run_default.tres")
const ARENA_SCENE: String = "res://scenes/arena/arena.tscn"
const MENU_SCENE: String = "res://scenes/ui/main_menu.tscn"

## 판이 끝난 뒤(승리·패배) 결과 화면이 뜰 때까지 기다리는 시간(초). 마지막 순간을 보여 준다.
@export var result_delay: float = 1.0

var _wave_index: int = 0
## 씬이 다시 시작될 때마다 올린다. 쉬는 중이던 타이머·선택 대기가 새 판에 끼어들지 않게 한다.
var _run_id: int = 0
## 판이 끝나 다시 시작을 기다리는 중. 죽음과 마지막 클리어가 겹쳐도 한 번만 끝낸다.
var _ended: bool = false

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


func _ready() -> void:
	Events.arena_ready.connect(_on_arena_ready)
	Events.enemy_died.connect(_on_enemy_died)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.wave_timed_out.connect(_on_wave_timed_out)
	Events.player_died.connect(_on_player_died)
	Events.run_start_requested.connect(_go_to.bind(ARENA_SCENE))
	Events.retry_requested.connect(_go_to.bind(ARENA_SCENE))
	Events.main_menu_requested.connect(_go_to.bind(MENU_SCENE))


func _on_arena_ready() -> void:
	_run_id += 1
	_ended = false
	# 선택 화면 중에 씬이 다시 시작돼도 멈춘 채로 시작하지 않게.
	get_tree().paused = false
	_wave_index = 0
	_level = 1
	_xp = 0
	_pending = 0
	_kills = 0
	_upgrades.clear()
	_pool = SkillUnlock.available(RUN.skill_pool, SaveManager.unlocked_skill_ids())
	_rng.randomize()
	_slots = []
	_slots.resize(Player.SKILL_ACTIONS.size())
	for i in mini(RUN.start_skills.size(), _slots.size()):
		_slots[i] = RUN.start_skills[i].duplicate()
	Events.skill_slots_changed.emit(_slots)
	_emit_xp()
	_start_wave()


func _start_wave() -> void:
	Events.wave_started.emit(_wave_index, RUN.waves.size(), RUN.waves[_wave_index])


func _on_enemy_died(_enemy_id: StringName, xp: int) -> void:
	if _ended:
		return
	_kills += 1
	var result: Array[int] = LevelUp.add_xp(_level, _xp, xp, RUN)
	_level = result[0]
	_xp = result[1]
	_pending += result[2]
	_emit_xp()


func _emit_xp() -> void:
	Events.xp_changed.emit(_level, _xp, LevelUp.xp_to_next(_level, RUN))


func _on_wave_cleared(wave_index: int) -> void:
	if _ended or wave_index != _wave_index:
		return
	if _wave_index >= RUN.waves.size() - 1:
		_end_run(true)
		return
	var run_id: int = _run_id
	var picked: bool = await _offer_level_ups(run_id)
	if run_id != _run_id:
		return
	Events.player_heal_granted.emit(RUN.heal_ratio)
	await get_tree().create_timer(RUN.pick_break_time if picked else RUN.wave_break_time).timeout
	if run_id != _run_id:
		return
	_wave_index += 1
	_start_wave()


## 쌓인 레벨업만큼 게임을 멈추고 고르게 한다. 하나라도 골랐으면 true.
func _offer_level_ups(run_id: int) -> bool:
	var picked: bool = false
	while _pending > 0:
		var choices: Array[LevelUp.Choice] = LevelUp.make_choices(_slots, _upgrades, RUN, _rng, _pool)
		if choices.is_empty():
			_pending = 0
			break
		get_tree().paused = true
		var texts: PackedStringArray = []
		for c in choices:
			texts.append(LevelUp.describe(c, RUN))
		Events.level_up_offered.emit(choices, texts, _slots)
		var picked_args: Array = await Events.level_up_chosen
		if run_id != _run_id:
			return picked
		LevelUp.apply(choices[clampi(picked_args[0], 0, choices.size() - 1)], _slots, _upgrades, RUN, picked_args[1])
		_pending -= 1
		picked = true
		Events.skill_slots_changed.emit(_slots)
	get_tree().paused = false
	return picked


## 시간이 끝나면 쉬지 않고 바로 다음 웨이브. 남은 적은 Arena가 그대로 둔다. 마지막 웨이브는 다 잡을 때까지 계속.
## 레벨업은 쌓아 두고 다음 클리어 때 고른다.
func _on_wave_timed_out(wave_index: int) -> void:
	if _ended or wave_index != _wave_index or _wave_index >= RUN.waves.size() - 1:
		return
	_wave_index += 1
	_start_wave()


func _on_player_died() -> void:
	_end_run(false)


func _end_run(victory: bool) -> void:
	if _ended:
		return
	_ended = true
	_run_id += 1
	get_tree().paused = false
	Events.run_ended.emit(victory)
	# 시간 초과로 넘긴 웨이브도 지나온 것으로 친다. 승리면 마지막(보스) 웨이브까지.
	var cleared: int = RUN.waves.size() if victory else _wave_index
	var reward: int = RunReward.reward(_kills, cleared, victory, RUN)
	SaveManager.add_currency(reward)
	if not SaveManager.save():
		push_warning("판 결과 저장 실패: 재화가 다음 실행에 남지 않을 수 있다")
	var result: Dictionary = {
		"victory": victory, "wave": _wave_index + 1, "total_waves": RUN.waves.size(),
		"kills": _kills, "level": _level, "reward": reward, "currency": SaveManager.get_currency(),
	}
	var run_id: int = _run_id
	await get_tree().create_timer(result_delay).timeout
	if run_id != _run_id:
		return
	get_tree().paused = true
	Events.run_result_ready.emit(result)


func _go_to(scene_path: String) -> void:
	# 쉬던 타이머·선택 대기가 새 씬에 끼어들지 않게.
	_run_id += 1
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)
