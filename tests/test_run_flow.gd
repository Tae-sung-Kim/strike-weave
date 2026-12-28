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
