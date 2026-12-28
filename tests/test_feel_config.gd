extends GutTest


func test_default_feel_loads_with_spec_defaults() -> void:
	var c: FeelConfig = load("res://data/feel/default_feel.tres")
	assert_almost_eq(c.hitstop_light, 0.05, 0.0001)
	assert_almost_eq(c.hitstop_heavy, 0.08, 0.0001)
	assert_almost_eq(c.hitstop_finisher, 0.12, 0.0001)
	assert_almost_eq(c.hit_flash_duration, 0.06, 0.0001)
	assert_almost_eq(c.shake_strength, 3.0, 0.0001)


func test_feel_autoload_has_config() -> void:
	assert_not_null(Feel.config)


func test_panel_makes_one_row_per_float() -> void:
	var panel: DebugFeelPanel = (load("res://scenes/ui/debug_feel_panel.tscn") as PackedScene).instantiate()
	add_child_autofree(panel)
	var floats: int = 0
	for p in Feel.config.get_property_list():
		if p["type"] == TYPE_FLOAT and (p["usage"] & PROPERTY_USAGE_EDITOR):
			floats += 1
	assert_eq(panel._rows.get_child_count(), floats)


func test_hitstop_for_each_strength() -> void:
	var c: FeelConfig = load("res://data/feel/default_feel.tres")
	assert_almost_eq(c.hitstop_for(SkillData.HitStrength.LIGHT), c.hitstop_light, 0.0001)
	assert_almost_eq(c.hitstop_for(SkillData.HitStrength.HEAVY), c.hitstop_heavy, 0.0001)
	assert_almost_eq(c.hitstop_for(SkillData.HitStrength.FINISHER), c.hitstop_finisher, 0.0001)
	assert_almost_eq(c.hitstop_for(99), c.hitstop_finisher, 0.0001, "범위 밖은 가장 센 값")


func test_heavy_skills_have_heavy_strength() -> void:
	for id in ["slam", "quake_smash", "ground_splitter", "launch_slash", "focus_burst", "explosive_arrow"]:
		var s: SkillData = load("res://data/skills/%s.tres" % id)
		assert_eq(s.hit_strength, SkillData.HitStrength.HEAVY, id)


func test_sfx_bus_exists_and_finisher_sound_registered() -> void:
	assert_gte(AudioServer.get_bus_index(Sfx.BUS), 0, "SFX 버스")
	assert_gte(AudioServer.get_bus_index(&"Music"), 0, "Music 버스")
	var lib: SfxLibrary = load("res://data/sfx/library.tres")
	var ids: Array = lib.sounds.map(func(d: SfxData) -> StringName: return d.id)
	assert_true(ids.has(&"hit_finisher"))


func test_skill_feel_defaults() -> void:
	var s: SkillData = SkillData.new()
	assert_almost_eq(s.windup_time, 0.06, 0.0001)
	assert_lt(s.lunge_distance, 0.0, "기본은 몸 모션 값")
	assert_almost_eq(s.effective_cancel_point(), 0.7, 0.0001)
	s.action = SkillData.Action.LEAP
	assert_almost_eq(s.effective_cancel_point(), 1.0, 0.0001, "도약은 끝까지")


func test_screen_and_spark_by_strength() -> void:
	var c: FeelConfig = FeelConfig.new()
	assert_eq(c.shake_for(0), 0.0, "LIGHT는 흔들림 없음")
	assert_gt(c.shake_for(2), c.shake_for(1))
	assert_gt(c.spark_scale_for(2), c.spark_scale_for(0))
	assert_eq(c.spark_count_for(0), 1)
	assert_eq(c.spark_count_for(2), 3)


func test_damage_number_size_bonus() -> void:
	var n: DamageNumbers = DamageNumbers.new()
	add_child_autofree(n)
	assert_eq(n.size_bonus(5), 0)
	assert_eq(n.size_bonus(35), 3)
	assert_eq(n.size_bonus(9999), Feel.config.number_size_max_bonus)
