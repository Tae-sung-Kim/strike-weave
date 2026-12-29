extends GutTest


func _weapon(tags: Array[StringName], bonus: float) -> WeaponData:
	var w: WeaponData = WeaponData.new()
	w.trait_tags = tags
	w.trait_bonus = bonus
	return w


func test_trait_applies_when_tag_matches() -> void:
	var w: WeaponData = _weapon([&"slash"], 0.1)
	assert_almost_eq(w.trait_multiplier([&"slash", &"fire"]), 1.1, 0.0001)
	assert_almost_eq(w.trait_multiplier([&"thrust"]), 1.0, 0.0001)
	assert_almost_eq(w.trait_multiplier([]), 1.0, 0.0001, "평타(태그 없음)는 영향 없음")


func test_trait_does_not_stack_for_multiple_tags() -> void:
	var w: WeaponData = _weapon([&"slash", &"fire"], 0.1)
	assert_almost_eq(w.trait_multiplier([&"slash", &"fire"]), 1.1, 0.0001)


func test_weapon_stats_in_data() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	for w in run.weapons:
		assert_gt(w.move_speed_scale, 0.0)
		assert_gt(w.attack_speed_scale, 0.0)
		assert_gt(w.damage_scale, 0.0)
		assert_gt(w.max_hp_scale, 0.0)
		assert_ne(w.trait_name, "")
		assert_true(not w.trait_tags.is_empty() or w.focus_per_hit > 0.0, "고유 특성이 있다")
	assert_gt(run.weapons[2].move_speed_scale, run.weapons[1].move_speed_scale, "활이 지팡이보다 빠르다")


func test_staff_and_bow_have_usable_start_skills() -> void:
	for path in ["res://data/weapons/staff.tres", "res://data/weapons/bow.tres"]:
		var w: WeaponData = load(path)
		assert_false(w.start_skills.is_empty(), "%s 시작 스킬" % path)
		for s in w.start_skills:
			assert_true(s.usable_with(w.weapon_type), "%s의 시작 스킬은 그 무기로 쓸 수 있다" % path)


func test_weapon_changes_player_max_hp() -> void:
	var path: String = SaveManager.save_path
	var before: Dictionary = SaveManager.data
	SaveManager.save_path = "user://zz_test_weapon_hp.dat"
	for id in ["default", "bow"]:
		SaveManager.data = SaveData.defaults()
		SaveManager.data["unlocked_weapons"] = [id]
		SaveManager.data["selected_weapon"] = id
		var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
		add_child(arena)
		assert_eq(arena.player.weapon.id, StringName(id))
		assert_eq(arena.player.health.max_hp, roundi(100 * arena.player.weapon.max_hp_scale), "%s 체력 배율이 최대 체력에 들어간다" % id)
		assert_eq(arena.player.health._hp, arena.player.health.max_hp, "가득 찬 체력으로 시작")
		arena.free()
	SaveManager.data = before
	SaveManager.save_path = path
	assert_gt((load("res://data/weapons/default.tres") as WeaponData).max_hp_scale, 1.0, "붙어서 싸우는 검은 더 튼튼하다")


func test_attack_speed_shortens_skill_motion_only() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	player._skill_scale = 1.25
	var skill: SkillData = SkillData.new()
	skill.motion_time = 0.5
	assert_almost_eq(player._skill_time(0.5, skill), 0.4, 0.0001)
	assert_almost_eq(player._skill_time(0.8, skill), 0.7, 0.0001, "돌진·모으기 0.3초는 그대로")
	skill.action = SkillData.Action.BLOCK
	assert_almost_eq(player._skill_time(1.0, skill), 1.0, 0.0001, "막기 시간은 그대로")


func test_worn_attack_speed_reaches_skill_motion() -> void:
	var data: Dictionary = SaveManager.data
	SaveManager.data = SaveData.defaults()
	var plain: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(plain)
	SaveManager.data["accessories"] = [{"uid": 1, "id": "ring_quick", "roll": 1.0, "opts": []}]
	SaveManager.data["equipped_accessories"] = {"ring": 1}
	var worn: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(worn)
	SaveManager.data = data
	assert_almost_eq(plain._skill_scale, 1.0, 0.0001)
	assert_almost_eq(worn._skill_scale, 1.1, 0.0001, "반지 공격 속도 +10%")
