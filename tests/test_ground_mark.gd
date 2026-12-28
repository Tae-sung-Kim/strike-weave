extends GutTest

const SCORCH: PackedScene = preload("res://scenes/effects/mark_scorch.tscn")


func test_marks_are_reused_and_capped() -> void:
	var pool: MarkPool = add_child_autofree(MarkPool.new())
	pool.max_marks = 2
	for i in 3:
		pool.lay(SCORCH, Vector2(i * 10, 0), 20.0, 1.0)
	assert_eq(pool.get_child_count(), 2, "넘으면 오래된 것부터 거둔다")
	assert_eq((pool.get_child(0) as Node2D).global_position.x, 10.0)
	var first: GroundMark = pool.get_child(0)
	first.modulate.a = 0.2
	pool._park(first)
	assert_eq(first.modulate, Color.WHITE, "쉬러 갈 때 초기값으로")
	pool.lay(SCORCH, Vector2.ZERO, 20.0, 1.0)
	assert_true(first.get_parent() == pool, "쉬던 것을 다시 쓴다")


func test_mark_returns_to_pool_after_fading() -> void:
	var pool: MarkPool = add_child_autofree(MarkPool.new())
	pool.lay(SCORCH, Vector2.ZERO, 20.0, 1.0)
	var mark: GroundMark = pool.get_child(0)
	await wait_seconds(mark.hold_time + mark.fade_time + 0.2)
	assert_eq(pool.get_child_count(), 0)


func test_no_mark_outside_the_room() -> void:
	var pool: MarkPool = add_child_autofree(MarkPool.new())
	pool.inside = func(p: Vector2) -> bool: return p.x > 0.0
	pool.lay(SCORCH, Vector2(-5, 0), 20.0, 1.0)
	assert_eq(pool.get_child_count(), 0)


func test_prototype_elements_have_shape_and_mark() -> void:
	for id: String in ["fire", "ice", "lightning"]:
		var element: ElementData = load("res://data/elements/%s.tres" % id)
		assert_not_null(element.slash_material, id)
		assert_not_null(element.ground_mark, id)


func test_reduced_fx_setting_stops_marks_only() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	var pool: MarkPool = add_child_autofree(MarkPool.new())
	player.caster.mark_pool = pool
	var skill: SkillData = (load("res://data/skills/fire_slash.tres") as SkillData).duplicate()
	skill.element = load("res://data/elements/fire.tres")
	var before: bool = SaveManager.get_setting("less_skill_fx")
	SaveManager.data["settings"]["less_skill_fx"] = true
	player.caster.leave_mark(skill, Vector2.ZERO, 24.0)
	assert_eq(pool.get_child_count(), 0, "줄이면 자국 없음")
	SaveManager.data["settings"]["less_skill_fx"] = false
	player.caster.leave_mark(skill, Vector2.ZERO, 24.0)
	assert_eq(pool.get_child_count(), 1)
	skill.element = null
	player.caster.leave_mark(skill, Vector2.ZERO, 24.0)
	assert_eq(pool.get_child_count(), 1, "속성이 없으면 자국 없음")
	SaveManager.data["settings"]["less_skill_fx"] = before


func test_old_save_gets_reduced_fx_off() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 35
	old["settings"].erase("less_skill_fx")
	assert_false(SaveData.migrate(old)["settings"]["less_skill_fx"])


func test_full_circle_shapes_can_be_filled() -> void:
	var fx: SkillEffects = autofree(SkillEffects.new())
	assert_gt(Geometry2D.triangulate_polygon(fx._make_fan(40.0, PI, fx.explosion_segments)).size(), 0, "폭발 원")
	assert_gt(Geometry2D.triangulate_polygon(fx._make_fan(40.0, PI, fx.spin_segments)).size(), 0, "회전 원")
	assert_gt(Geometry2D.triangulate_polygon(fx._make_blades(40.0, 4, 0.45, 64)).size(), 0, "날 달린 회전")


func test_late_hit_mark_keeps_cast_power() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	var caster: SkillCaster = player.caster
	var pool: MarkPool = add_child_autofree(MarkPool.new())
	caster.mark_pool = pool
	var skill: SkillData = (load("res://data/skills/fire_slash.tres") as SkillData).duplicate()
	skill.element = load("res://data/elements/fire.tres")
	var before: bool = SaveManager.get_setting("less_skill_fx")
	SaveManager.data["settings"]["less_skill_fx"] = false
	caster.boost.level = 2
	var cast_boost: Array = caster.boost.snapshot()
	# 떨어지기 전에 평타를 쳐 강화가 풀린 상황.
	caster.boost.level = 0
	caster._rain_impact(Vector2.ZERO, skill, 24.0, cast_boost)
	SaveManager.data["settings"]["less_skill_fx"] = before
	var mark: GroundMark = pool.get_child(0)
	assert_almost_eq(mark._glow.modulate.r, 1.0 + 2 * caster.effects.power_per_level, 0.001, "쓸 때의 강화 단계로 빛난다")
	assert_eq(caster.boost.level, 0, "맞은 뒤 지금 값은 그대로")
