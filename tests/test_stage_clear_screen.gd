extends GutTest
# 단계 클리어 창: 글자 만들기, 단계 모드에서 단계를 깨면 창이 열리고 멈추며, 다시 도전을 고르면 그 단계부터 새로 시작한다.

var _orig_path: String
var _orig_data: Dictionary
var _offered: Array[Dictionary] = []


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data.duplicate(true)
	SaveManager.save_path = "user://zz_test_stage_clear.json"
	SaveManager.data = SaveData.defaults()
	# 업적 재화 보상(평타만 클리어 등)이 판 보상 계산에 섞이지 않게 모두 받은 것으로 둔다.
	for def in Achievements.LIST.items:
		SaveManager.data["achievements"]["paid"].append(String(def.id))
	RunManager.selected_mode = 0
	RunManager._wave_index = 0
	RunManager._start_index = 0
	gut.process_mode = Node.PROCESS_MODE_ALWAYS
	process_mode = Node.PROCESS_MODE_ALWAYS
	_offered.clear()
	Events.stage_clear_offered.connect(_on_offered)


func after_each() -> void:
	Events.stage_clear_offered.disconnect(_on_offered)
	get_tree().paused = false
	RunManager._run_id += 1
	# "다시 도전"이 연 의뢰 창을 닫는다. 열어 두면 다음에 의뢰를 고르는 테스트가 이 판까지 시작시킨다.
	if RunManager._asking_quest:
		RunManager._quest_dialog._choose(QuestDialog.BACK)
	for p in [SaveManager.save_path, SaveManager.save_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func _on_offered(info: Dictionary) -> void:
	_offered.append(info)


func test_lines_show_stage_time_best_and_new_record() -> void:
	var info: Dictionary = {"stage": 3, "time": 41.0, "best": 35.0, "new_record": false}
	var text: Array[String] = StageClearScreen.lines(info, "S%d", "T%s", "B%s", "NEW")
	assert_eq(text, ["S3", "T0:41", "B0:35"] as Array[String])
	info["new_record"] = true
	assert_eq(StageClearScreen.lines(info, "S%d", "T%s", "B%s", "NEW").back(), "NEW")


func test_clearing_a_stage_opens_the_window_and_pauses() -> void:
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	for i in 4:
		await get_tree().process_frame
	Events.wave_cleared.emit(RunManager._wave_index)
	await get_tree().process_frame
	assert_eq(_offered.size(), 1)
	assert_eq(_offered[0]["stage"], 1)
	assert_true(get_tree().paused, "고르는 동안 게임이 멈춘다")
	assert_true(_offered[0]["new_record"], "처음 깬 단계는 기록이 생긴다")
	Events.stage_clear_chosen.emit(&"next")
	# 첫 단계를 깨면 의뢰가 열려 고르는 창이 이어서 뜬다.
	RunManager._quest_dialog._choose(RunQuests.SKIP)
	await get_tree().process_frame
	assert_false(get_tree().paused)


func test_retry_selects_the_cleared_stage_as_start() -> void:
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	for i in 4:
		await get_tree().process_frame
	SaveManager.data["weapon_stages"][RunManager.weapon_id()] = {"unlocked": 5, "selected": 5}
	RunManager._wave_index = 2
	RunManager._start_index = 0
	Events.wave_cleared.emit(2)
	await get_tree().process_frame
	Events.stage_clear_chosen.emit(&"retry")
	await get_tree().process_frame
	assert_eq(SaveManager.selected_stage(RunManager.weapon_id()), 3, "방금 깬 3단계부터 다시")
	var expected: int = RunReward.total(RunManager._kills, 3, false, RunManager.RUN, RunManager.mode(), RunManager.tier(), RunManager.tier_index(), RunReward.stage_extra(RunManager.RUN.reward_per_wave, 3, RunManager.mode().stage_spec))
	assert_eq(SaveManager.get_currency(), expected, "방금 깬 3단계까지 웨이브 보상에 들어간다")
	assert_eq(SaveManager.data["achievements"]["stats"].get(AchievementRules.RUNS, 0.0), 1.0, "다시 도전도 판 수에 센다")


func test_menu_keeps_rewards_and_selects_next_stage() -> void:
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	for i in 4:
		await get_tree().process_frame
	SaveManager.data["weapon_stages"][RunManager.weapon_id()] = {"unlocked": 5, "selected": 5}
	RunManager._wave_index = 2
	RunManager._start_index = 0
	Events.wave_cleared.emit(2)
	await get_tree().process_frame
	Events.stage_clear_chosen.emit(&"menu")
	await get_tree().process_frame
	assert_true(RunManager._ended, "메인으로 고르면 판이 끝난다")
	assert_eq(SaveManager.selected_stage(RunManager.weapon_id()), 4, "다음에 시작하면 4단계부터")
	var expected: int = RunReward.total(RunManager._kills, 3, false, RunManager.RUN, RunManager.mode(), RunManager.tier(), RunManager.tier_index(), RunReward.stage_extra(RunManager.RUN.reward_per_wave, 3, RunManager.mode().stage_spec))
	assert_eq(SaveManager.get_currency(), expected, "깬 단계까지 보상은 받는다")


func _finish_after_clearing(start_selected: int, cleared_stage: int, unlocked: int) -> int:
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	for i in 4:
		await get_tree().process_frame
	var weapon: String = RunManager.weapon_id()
	SaveManager.data["weapon_stages"][weapon] = {"unlocked": unlocked, "selected": start_selected}
	RunManager._ledger.last_cleared = cleared_stage
	RunManager._end_run(false)
	return SaveManager.selected_stage(weapon)


func test_after_a_run_the_next_start_is_the_stage_after_the_last_cleared() -> void:
	assert_eq(await _finish_after_clearing(4, 5, 6), 6, "4에서 시작해 5를 깨고 끝 → 6")


func test_run_without_a_clear_keeps_the_chosen_stage() -> void:
	assert_eq(await _finish_after_clearing(3, 0, 6), 3)


func test_next_start_never_passes_the_unlocked_stage() -> void:
	assert_eq(await _finish_after_clearing(2, 6, 6), 6)


func test_item_counts_groups_same_item_in_pick_order() -> void:
	var a: Resource = Resource.new()
	var b: Resource = Resource.new()
	var groups: Array[Dictionary] = StageClearScreen.item_counts([a, b, a])
	assert_eq(groups.size(), 2)
	assert_eq(groups[0]["item"], a)
	assert_eq(groups[0]["count"], 2)
	assert_eq(groups[1]["count"], 1)
	assert_true(StageClearScreen.item_counts([]).is_empty())


func test_clear_window_reward_counts_the_cleared_stage() -> void:
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	for i in 4:
		await get_tree().process_frame
	SaveManager.data["weapon_stages"][RunManager.weapon_id()] = {"unlocked": 5, "selected": 5}
	RunManager._wave_index = 2
	RunManager._start_index = 2
	Events.wave_cleared.emit(2)
	await get_tree().process_frame
	var expected: int = RunReward.total(RunManager._kills, 1, false, RunManager.RUN, RunManager.mode(), RunManager.tier(), RunManager.tier_index(), RunReward.stage_extra(RunManager.RUN.reward_per_wave, 3, RunManager.mode().stage_spec))
	assert_eq(_offered[0]["reward"], expected, "방금 깬 단계 보상이 창에 바로 보인다")
	Events.stage_clear_chosen.emit(&"menu")
	await get_tree().process_frame
	assert_eq(SaveManager.get_currency(), expected, "창에 보인 만큼 받는다")


func test_reward_parts_split_kills_stages_and_first_bonus() -> void:
	var info: Dictionary = {"reward": 76, "kill_reward": 6, "first_bonus": 60}
	assert_eq(StageClearScreen.reward_parts(info, "K%s", "S%s", "F%s"), ["K6", "S10", "F60"] as Array[String])
	info["first_bonus"] = 0
	info["reward"] = 16
	assert_eq(StageClearScreen.reward_parts(info, "K%s", "S%s", "F%s"), ["K6", "S10"] as Array[String], "보너스가 없으면 뺀다")


func test_next_stage_pays_out_and_quitting_later_loses_only_the_new_stage() -> void:
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	for i in 4:
		await get_tree().process_frame
	SaveManager.data["weapon_stages"][RunManager.weapon_id()] = {"unlocked": 5, "selected": 5}
	RunManager._wave_index = 2
	RunManager._start_index = 2
	RunManager._drops.append(load("res://data/elements/acid.tres"))
	Events.wave_cleared.emit(2)
	await get_tree().process_frame
	var paid: int = _offered[0]["reward"]
	Events.stage_clear_chosen.emit(&"next")
	await get_tree().process_frame
	assert_eq(SaveManager.get_currency(), paid, "다음 단계를 고르면 깬 단계까지 바로 받는다")
	assert_true(RunManager._drops.is_empty(), "주운 아이템은 보관함으로 갔다")
	assert_eq(RunManager.pending_reward(), 0, "새 단계는 0부터")
	Events.run_abandoned.emit(false)
	await get_tree().process_frame
	assert_eq(SaveManager.get_currency(), paid, "그만둬도 받은 것은 남는다")


func test_finished_quest_is_in_the_reward_and_paid_once() -> void:
	SaveManager.data["weapon_stages"]["default"] = {"unlocked": 5, "selected": 3}
	SaveManager.data["quests"] = {"offers": [{"id": "stages", "reward": "currency:50"}], "choice": "stages", "count": 2}
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	for i in 4:
		await get_tree().process_frame
	Events.wave_cleared.emit(RunManager._wave_index)
	var info: Dictionary = _offered[0]
	assert_eq(info["quest_reward"], 50)
	assert_eq(SaveManager.get_currency(), info["currency"], "고르기 전에는 아직 안 준다")
	Events.stage_clear_chosen.emit(&"next")
	assert_eq(SaveManager.get_currency(), info["currency"] + info["reward"], "창에 적힌 만큼 받는다")
	assert_eq(SaveManager.data["quests"]["last"], "stages", "방금 깬 의뢰를 기억한다")
	RunManager._quest_dialog._choose(RunQuests.SKIP)
	await get_tree().process_frame
