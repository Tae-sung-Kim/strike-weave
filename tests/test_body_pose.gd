extends GutTest


func _skill(action: SkillData.Action) -> SkillData:
	var skill: SkillData = SkillData.new()
	skill.action = action
	return skill


func test_every_pose_returns_to_rest() -> void:
	for action: SkillData.Action in SkillData.Action.values():
		var body: Node2D = add_child_autofree(Node2D.new())
		var pose: BodyPose = BodyPose.new(body)
		pose.play(_skill(action), 0.0, 1.0)
		pose._tween.custom_step(0.2)
		assert_ne(body.transform, Transform2D.IDENTITY, "모션 중에는 자세가 있다: %d" % action)
		pose._tween.custom_step(0.9)
		assert_almost_eq(body.rotation, 0.0, 0.001, "기울기 %d" % action)
		assert_almost_eq(body.scale, Vector2.ONE, Vector2(0.001, 0.001), "크기 %d" % action)


func test_pose_leans_toward_aim() -> void:
	for aim: float in [0.0, PI]:
		var body: Node2D = add_child_autofree(Node2D.new())
		var pose: BodyPose = BodyPose.new(body)
		pose.play(_skill(SkillData.Action.DASH_STRIKE), aim, 1.0)
		pose._tween.custom_step(0.5)
		assert_eq(signf(body.rotation), signf(cos(aim)))


func test_dodge_cuts_pose() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	player.set_physics_process(false)
	player.motion_fx.strike(_skill(SkillData.Action.SLAM), 0.0, 1.0)
	await wait_seconds(0.2)
	assert_ne(player.body.rotation, 0.0)
	player.motion_fx.start_dodge(Vector2.RIGHT)
	assert_eq(player.body.rotation, 0.0)
	assert_eq(player.body.scale, Vector2.ONE)


func test_ghosts_wear_the_look() -> void:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	var before: Dictionary = SaveManager.data["selected_look"].duplicate()
	var done: Array = SaveManager.data["achievements"]["done"].duplicate()
	SaveManager.data["achievements"]["done"].append("play_10h")
	SaveManager.data["selected_look"]["cloak"] = "cloak_traveler"
	add_child_autofree(player)
	SaveManager.data["selected_look"] = before
	SaveManager.data["achievements"]["done"] = done
	var back: Node = player.body.get_node("Back")
	assert_gt(back.get_child_count(), 0, "망토를 입었다")
	for ghost in player.motion_fx._ghosts:
		assert_eq(ghost.get_node("Body/Back").get_child_count(), back.get_child_count(), "잔상도 망토를 입는다")


func test_sway_trails_behind_movement() -> void:
	var tail: Node2D = Node2D.new()
	tail.set_script(load("res://scenes/effects/sway.gd"))
	tail.set("angle_deg", 0.0)
	tail.set("drag_deg", 20.0)
	add_child_autofree(tail)
	for i in 30:
		tail.position.x += 2.0
		tail.set("_base_position", tail.position)
		tail._process(1.0 / 60.0)
	assert_gt(tail.rotation, deg_to_rad(15.0), "오른쪽으로 가면 아래쪽 끝이 왼쪽으로 끌린다")


func test_ghost_copies_moving_parts() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	player.set_physics_process(false)
	var tail: Node2D = player.body.get_node("ScarfTail")
	tail.rotation = 0.7
	player.body.rotation = 0.2
	player.motion_fx.dodge_tick(1.0)
	assert_almost_eq((player.motion_fx._ghosts[0].get_node("Body/ScarfTail") as Node2D).rotation, 0.7, 0.001)
	assert_almost_eq((player.motion_fx._ghosts[0].get_node("Body") as Node2D).rotation, 0.2, 0.001)
