extends GutTest
# 판 진행 흐름(보스 러시 모드의 웨이브를 일반 웨이브 둘로 잠깐 바꿔서 쓴다): 시간 초과로 넘어간 웨이브의 남은 적이 다음 웨이브에 이어지고, 다 잡으면 wave_cleared가 한 번만 온다.
# RunManager·Arena를 실제로 띄우고 run_default의 웨이브 1·2 수치를 잠깐 줄였다가 되돌린다.

var _saved: Array = []
var _cleared: Array[int] = []
var _rush_waves: Array[WaveData] = []
var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	# 판 흐름이 기록·보상을 저장하므로 진짜 세이브가 아닌 임시 파일을 쓴다.
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data.duplicate(true)
	SaveManager.save_path = "user://zz_test_run_flow.json"
	SaveManager.data = SaveData.defaults()
	# 앞선 테스트가 남긴 웨이브 번호가 아레나 준비(다음 프레임) 전에 남아 있지 않게.
	RunManager._wave_index = 0
	RunManager._start_index = 0
	RunManager.selected_mode = RunManager.MODES.find(preload("res://data/modes/boss_rush.tres"))
	_rush_waves = RunManager.mode().waves.duplicate()
	RunManager.mode().waves = [RunManager.RUN.waves[0], RunManager.RUN.waves[1], RunManager.RUN.waves[1]]
	gut.process_mode = Node.PROCESS_MODE_ALWAYS
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cleared.clear()
	_saved.clear()
	for i in 2:
		var w: WaveData = RunManager.RUN.waves[i]
		_saved.append([w.time_limit, w.spawn_interval, w.max_alive])
	var w0: WaveData = RunManager.RUN.waves[0]
	w0.time_limit = 0.3
	w0.spawn_interval = 0.05
	w0.max_alive = 3
	var w1: WaveData = RunManager.RUN.waves[1]
	w1.time_limit = 999.0
	w1.spawn_interval = 0.02
	w1.max_alive = 50
	Events.wave_cleared.connect(_on_cleared)


func after_each() -> void:
	for p in [SaveManager.save_path, SaveManager.save_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data
	RunManager.mode().waves = _rush_waves
	RunManager.selected_mode = 0
	Events.wave_cleared.disconnect(_on_cleared)
	for i in 2:
		var w: WaveData = RunManager.RUN.waves[i]
		w.time_limit = _saved[i][0]
		w.spawn_interval = _saved[i][1]
		w.max_alive = _saved[i][2]
	# 클리어 뒤 대기(멈춤)를 풀고, 이 판의 대기가 다음 테스트에 끼어들지 않게 한다.
	RunManager._run_id += 1
	get_tree().paused = false


func _on_cleared(index: int) -> void:
	_cleared.append(index)


func test_timed_out_leftovers_carry_and_clear_once() -> void:
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	var player: Player = arena.get_node("Bodies/Player")
	player.health.grant_invuln(999.0)
	var pool: EnemyPool = arena.get_node("Bodies/EnemyPool")
	# 웨이브 1이 시간 초과로 넘어갈 때까지(남은 적이 생김).
	var t0: int = Time.get_ticks_msec()
	while RunManager._wave_index == 0 and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().physics_frame
	assert_eq(RunManager._wave_index, 1, "시간 초과로 웨이브 2 시작")
	assert_gt(arena._alive + arena._queue.size() - arena._next, 10, "웨이브 1의 남은 적이 이어짐(웨이브 2는 10마리)")
	# 살아 있는 적을 계속 잡는다.
	t0 = Time.get_ticks_msec()
	while _cleared.is_empty() and Time.get_ticks_msec() - t0 < 8000:
		for child in pool.get_children():
			var enemy: Enemy = child as Enemy
			if enemy != null and not enemy._dead:
				enemy.take_damage(99999, Vector2.ZERO)
		await get_tree().physics_frame
	assert_eq(_cleared, [1] as Array[int], "웨이브 2로 한 번만 클리어(웨이브 1은 따로 클리어되지 않음)")
	assert_eq(arena._alive, 0)


func test_losing_window_focus_pauses_only_the_battle() -> void:
	var before: Node = get_tree().current_scene
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	get_tree().root.add_child(arena)
	await get_tree().process_frame
	RunManager.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_false(get_tree().paused, "아레나가 지금 화면이 아니면 그대로")
	get_tree().current_scene = arena
	RunManager.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(get_tree().paused, "전투 중에는 멈춤")
	assert_true(RunManager._menu_paused, "일시정지 메뉴가 열림")
	RunManager.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_true(get_tree().paused, "두 번 벗어나도 멈춘 채")
	Events.pause_requested.emit()
	assert_false(get_tree().paused, "계속하기로 풀림")
	RunManager._choosing = true
	RunManager.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_false(RunManager._menu_paused, "클리어 창에서는 안 열림")
	RunManager._choosing = false
	get_tree().current_scene = before
	arena.free()


## 마지막 적이 떨군 아이템은 클리어를 알리기 전에 이번 판 드랍에 들어온다(보스 전리품이 사라지지 않게).
func test_last_enemy_loot_arrives_before_clear() -> void:
	var w0: WaveData = RunManager.RUN.waves[0]
	w0.time_limit = 999.0
	w0.max_alive = 50
	var arena: Node = add_child_autofree(load("res://scenes/arena/arena.tscn").instantiate())
	arena.get_node("Bodies/Player").health.grant_invuln(999.0)
	var pool: EnemyPool = arena.get_node("Bodies/EnemyPool")
	var item: ElementData = RunManager.RUN.drop_runes[0].duplicate()
	var dropped: Array[bool] = [false]
	var had_item: Array[bool] = []
	var on_died: Callable = func(_data: EnemyData, at: Vector2) -> void:
		if arena._alive == 0 and not arena._wave_active and not dropped[0]:
			dropped[0] = true
			Events.loot_dropped.emit(item, at)
	var on_clear: Callable = func(_index: int) -> void: had_item.append(RunManager._drops.has(item))
	Events.enemy_died.connect(on_died)
	Events.wave_cleared.connect(on_clear)
	var t0: int = Time.get_ticks_msec()
	while had_item.is_empty() and Time.get_ticks_msec() - t0 < 8000:
		for child in pool.get_children():
			var enemy: Enemy = child as Enemy
			if enemy != null and not enemy._dead:
				enemy.take_damage(99999, Vector2.ZERO)
		await get_tree().physics_frame
	Events.enemy_died.disconnect(on_died)
	Events.wave_cleared.disconnect(on_clear)
	assert_true(dropped[0], "마지막 적이 떨굼")
	assert_eq(had_item, [true] as Array[bool], "클리어보다 먼저 들어옴")


## 방이 바뀌며 어두워지는 동안 연 메뉴(Esc·창 벗어남)는 화면이 밝아져도 게임을 멈춘 채 둔다.
func test_menu_opened_during_room_fade_keeps_pause() -> void:
	var rush: int = RunManager.selected_mode
	RunManager.selected_mode = 0
	var before: Node = get_tree().current_scene
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	get_tree().root.add_child(arena)
	get_tree().current_scene = arena
	await get_tree().process_frame
	await get_tree().process_frame
	# 부르면 클리어 창이 바로 열려 고르기를 기다린다.
	RunManager.stages.on_wave_cleared(RunManager._wave_index)
	Events.stage_clear_chosen.emit(&"next")
	# 첫 단계를 깨면 의뢰가 열려 고르는 창이 먼저 뜬다.
	RunManager._quest_dialog._choose(RunQuests.SKIP)
	var t0: int = Time.get_ticks_msec()
	while not get_tree().paused and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	assert_true(get_tree().paused, "방 전환이 시작됨")
	var wave: int = RunManager._wave_index
	RunManager.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_true(RunManager._menu_paused, "암전 중 창을 벗어나도 메뉴가 열림")
	t0 = Time.get_ticks_msec()
	while RunManager._wave_index == wave and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(RunManager._wave_index, wave + 1, "다음 방으로 넘어감")
	assert_true(RunManager._menu_paused)
	assert_true(get_tree().paused, "메뉴가 열려 있으면 멈춘 채")
	Events.pause_requested.emit()
	assert_false(get_tree().paused, "계속하기로 풀림")
	get_tree().current_scene = before
	arena.free()
	RunManager.selected_mode = rush


## 의뢰를 깨고 "다음 단계"를 누르면 보상을 받고, 다음 단계 전에 새 의뢰를 고른다. 진행 중이면 묻지 않는다.
func test_next_stage_asks_for_a_new_quest_after_completing_one() -> void:
	var rush: int = RunManager.selected_mode
	RunManager.selected_mode = 0
	SaveManager.data["quests"] = {"offers": [{"id": "dodge", "reward": "currency:300"}], "choice": "dodge", "count": 0}
	var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	var quests: RunQuests = RunManager.quests
	assert_not_null(quests.quest, "의뢰 진행 중")
	RunManager.stages.on_wave_cleared(RunManager._wave_index)
	Events.stage_clear_chosen.emit(&"next")
	assert_false(RunManager._quest_dialog.visible, "못 깬 의뢰는 그대로 이어진다")
	RunManager._run_id += 1
	quests.count = quests.quest.target
	quests.done = true
	RunManager.stages.on_wave_cleared(RunManager._wave_index)
	Events.stage_clear_chosen.emit(&"next")
	assert_true(RunManager._quest_dialog.visible, "새 의뢰 창")
	assert_true(get_tree().paused, "고르는 동안 멈춤")
	assert_false(RunManager._can_pause(), "고르는 동안 일시정지 메뉴는 안 열린다")
	var next_id: String = quests.offers()[0]["id"]
	RunManager._quest_dialog._choose(next_id)
	assert_false(get_tree().paused)
	assert_eq(String(quests.quest.id), next_id, "새 의뢰로 이어진다")
	assert_eq(quests.count, 0)
	RunManager.selected_mode = rush


## 무한 모드와 보스 러시는 클리어 창이 없으니 다음으로 넘어가는 사이에 새 의뢰를 고른다.
func test_endless_and_rush_ask_between_waves() -> void:
	var rush: int = RunManager.selected_mode
	SaveManager.data["weapon_stages"] = {"default": {"unlocked": 6, "selected": 1, "bonus": 5}}
	for i in [rush, RunManager.MODES.find(load("res://data/modes/endless.tres"))]:
		RunManager.selected_mode = i
		SaveManager.data["quests"] = {"offers": [{"id": "dodge", "reward": "currency:100"}], "choice": "dodge", "count": 6}
		var arena: Node = load("res://scenes/arena/arena.tscn").instantiate()
		add_child(arena)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_true(RunManager.quests.done)
		var money: int = SaveManager.get_currency()
		RunManager.stages.on_wave_cleared(RunManager._wave_index)
		assert_true(RunManager._quest_dialog.visible, "새 의뢰 창 %s" % RunManager.mode().display_name)
		assert_eq(SaveManager.get_currency(), money + 100, "깬 보상은 바로")
		RunManager._quest_dialog._choose(RunManager.quests.offers()[0]["id"])
		assert_false(get_tree().paused)
		assert_true(RunManager.quests.is_running())
		RunManager._run_id += 1
		RunManager._ended = true
		arena.free()
	RunManager.selected_mode = rush
