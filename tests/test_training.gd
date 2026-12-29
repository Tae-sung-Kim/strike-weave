extends GutTest
# 연습장: 허수아비만 있고 죽지 않으며, 업적·의뢰·재화·기록이 쌓이지 않는다.

var _path: String
var _data: Dictionary
var _arena: Arena


func before_each() -> void:
	_path = SaveManager.save_path
	_data = SaveManager.data
	SaveManager.save_path = "user://zz_test_training.dat"
	SaveManager.data = SaveData.defaults()
	RunManager.training = true
	_arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child(_arena)
	await wait_physics_frames(3)


func after_each() -> void:
	_arena.free()
	RunManager.training = false
	RunManager._ended = true
	SaveManager.data = _data
	SaveManager.save_path = _path


func _dummies() -> Array:
	return _arena.pool.get_children().filter(func(n: Node) -> bool: return n is Enemy)


func test_dummies_stay_and_never_die() -> void:
	assert_eq(_dummies().size(), 6)
	var one: Enemy = _dummies()[0]
	var home: Vector2 = one.global_position
	one.take_damage(999999, Vector2(500, 0))
	await wait_physics_frames(10)
	assert_false(one.is_dead())
	assert_eq(one.global_position, home, "밀려나지 않는다")
	assert_eq(_arena.player.health._hp, _arena.player.health.max_hp, "맞아도 체력이 줄지 않는다")
	assert_eq(_arena.map_nodes.size(), 0, "기둥이 없다")


func test_dummies_attack_without_damage() -> void:
	var player: Player = _arena.player
	var hits: Array = []
	player.health.damaged.connect(hits.append)
	# 왼쪽 허수아비 옆(내려찍기 범위): 내려찍기에 맞는다.
	player.global_position = _dummies()[0].global_position + Vector2(-25, 0)
	await wait_physics_frames(70)
	assert_gt(hits.size(), 0, "근접 공격에 맞는다")
	# 멀리 서 있으면 쏘는 허수아비의 화살이 날아온다.
	hits.clear()
	player.global_position = Vector2(330, 160)
	await wait_physics_frames(200)
	assert_gt(hits.size(), 0, "원거리 공격에 맞는다")
	assert_eq(player.health._hp, player.health.max_hp, "대미지는 없다")


func test_nothing_is_recorded() -> void:
	var before: Dictionary = SaveManager.data.duplicate(true)
	var fresh: Array = []
	var on_achieved: Callable = func(def: AchievementData) -> void: fresh.append(def.id)
	Achievements.achieved.connect(on_achieved)
	Events.combo_landed.emit(3.0, Vector2.ZERO)
	Events.combo_boosted.emit(50, 3)
	Events.perfect_dodge.emit(Vector2.ZERO)
	for i in 10:
		Events.reaction_seen.emit("REACTION_MELT")
	Achievements.achieved.disconnect(on_achieved)
	assert_eq(fresh, [])
	for d in [before, SaveManager.data]:
		d["achievements"]["stats"].erase(AchievementRules.PLAY_TIME)
	assert_eq_deep(SaveManager.data, before)


func test_order_label() -> void:
	var panel: TrainingPanel = _arena.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is TrainingPanel)[0]
	var slots: Array[SkillData] = panel._slots
	var hit: Callable = func(index: int, multiplier: float) -> void:
		Events.skill_used.emit(index, 1.0)
		for i in 2:
			if multiplier != 1.0:
				Events.combo_landed.emit(multiplier, Vector2.ZERO)
			Events.skill_damage_dealt.emit(10, false, slots[index])
	hit.call(0, 1.0)
	hit.call(1, 1.5)
	assert_eq(panel._order_label.text, "%s → %s  ×1.5" % [slots[0].title(), slots[1].title()], "여러 마리를 맞혀도 순서는 하나")
	hit.call(1, 1.2)
	assert_eq(panel._order_label.text, "%s → %s  ×1.2" % [slots[1].title(), slots[1].title()], "같은 스킬을 이어 썼을 때")


func test_leaving_restores_music_and_stays_unpaused() -> void:
	watch_signals(Events)
	RunManager._changing_scene = true
	RunManager._on_run_abandoned(false)
	RunManager._changing_scene = false
	assert_signal_emitted_with_parameters(Events, "pause_changed", [false])


func test_dps() -> void:
	assert_eq(TrainingPanel.dps([], 10.0, 5.0), 0.0)
	assert_eq(TrainingPanel.dps([[10.0, 30]], 10.0, 5.0), 30.0, "막 친 순간은 1초로 본다")
	assert_eq(TrainingPanel.dps([[6.0, 100], [8.0, 100]], 10.0, 5.0), 50.0)
