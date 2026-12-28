extends GutTest
# 패드 입력 액션이 Input Map에 들어 있고 PadAim이 장치별로 조준점을 정한다.


func test_pad_events_exist_for_all_actions() -> void:
	for action in ["attack", "dodge", "pause", "skill_1", "skill_2", "skill_3", "skill_4", "skill_5", "move_left", "move_right", "move_up", "move_down", "aim_left", "aim_right", "aim_up", "aim_down"]:
		var pad: bool = false
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				pad = true
		assert_true(pad, action)


func test_mouse_aim_when_pad_inactive() -> void:
	var p: PadAim = autofree(PadAim.new())
	assert_eq(p.point(Vector2.ZERO, Vector2(10, 20), 0.0), Vector2(10, 20))


func test_pad_keeps_last_angle_when_stick_idle() -> void:
	var p: PadAim = autofree(PadAim.new())
	p.active = true
	var at: Vector2 = p.point(Vector2(5, 5), Vector2(999, 999), PI / 2.0)
	assert_almost_eq(at.x, 5.0, 0.01)
	assert_almost_eq(at.y, 5.0 + p.aim_distance, 0.01)


func test_joypad_motion_switches_to_pad_and_mouse_back() -> void:
	var p: PadAim = autofree(PadAim.new())
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_RIGHT_X
	motion.axis_value = 0.9
	p._input(motion)
	assert_true(p.active)
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.relative = Vector2(5, 0)
	p._input(move)
	assert_false(p.active)


func test_stick_reaches_enemy_in_its_direction() -> void:
	var p: PadAim = autofree(PadAim.new())
	var points: Array[Vector2] = [Vector2(200, 20), Vector2(230, 0), Vector2(0, 50)]
	assert_almost_eq(p.distance_toward(Vector2.ZERO, 0.0, points), points[0].length(), 0.01, "스틱 쪽에서 가장 가까운 적까지")
	assert_eq(p.distance_toward(Vector2.ZERO, PI, points), p.aim_distance, "그 방향에 적이 없으면 기본 거리")
	assert_eq(p.distance_toward(Vector2.ZERO, 0.0, [Vector2(p.auto_range + 10.0, 0)]), p.aim_distance, "너무 먼 적은 무시")


## 스틱을 밀면 조준점이 그 방향의 적까지 간다(방향은 스틱 그대로).
func test_point_uses_enemy_distance_when_stick_pushed() -> void:
	var p: PadAim = add_child_autofree(PadAim.new())
	p.active = true
	var enemy: Enemy = load("res://scenes/enemies/enemy.tscn").instantiate()
	enemy.data = load("res://data/enemies/tank.tres")
	add_child_autofree(enemy)
	enemy.global_position = Vector2(200, 0)
	Input.action_press("aim_right")
	var at: Vector2 = p.point(Vector2.ZERO, Vector2.ZERO, 0.0)
	Input.action_release("aim_right")
	assert_almost_eq(at.x, 200.0, 0.01)
	assert_almost_eq(at.y, 0.0, 0.01)
