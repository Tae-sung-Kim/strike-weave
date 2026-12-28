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


func test_every_element_has_its_own_slash_hit_and_mark() -> void:
	var seen: Dictionary = {}
	for id: String in ["fire", "water", "ice", "lightning", "earth", "poison", "wind"]:
		var element: ElementData = load("res://data/elements/%s.tres" % id)
		assert_eq(element.looks(), [element] as Array[Resource], "%s는 자기 그림" % id)
		assert_not_null(element.hit_effect, id)
		assert_not_null(element.ground_mark, id)
		var shader: Shader = (element.slash_material as ShaderMaterial).shader
		assert_false(seen.has(shader), "%s 베기 모양은 다른 속성과 다르다" % id)
		seen[shader] = true


func test_fused_elements_mix_two_of_their_components() -> void:
	var fused: int = 0
	var pairs: Dictionary = {}
	for file in DirAccess.get_files_at("res://data/elements"):
		var element: ElementData = load("res://data/elements/" + file) as ElementData
		if element == null or not element.fused or element.id == &"ice":
			continue
		fused += 1
		assert_eq(element.looks().size(), 2, file)
		assert_false(pairs.has(element.looks()), "%s 그림 조합은 다른 속성과 겹치지 않는다" % file)
		pairs[element.looks()] = true
		for look: ElementData in element.looks():
			assert_not_null(look.slash_material, file)
			# 얼음은 물 + 바람이라 태그 대신 재료로 확인한다.
			var tags: Array = look.components if not look.components.is_empty() else [look.tag]
			for tag in tags:
				assert_true(element.components.has(tag), "%s의 재료가 아닌 그림 %s" % [file, tag])
	assert_eq(fused, 12)


func test_reduced_fx_setting_stops_marks_only() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	var pool: MarkPool = add_child_autofree(MarkPool.new())
	player.caster.mark_pool = pool
	player.caster.effects.weapon_level = 10
	var skill: SkillData = (load("res://data/skills/slash.tres") as SkillData).duplicate()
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
	caster.effects.weapon_level = 10
	var skill: SkillData = (load("res://data/skills/slash.tres") as SkillData).duplicate()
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


func test_element_fx_grows_with_weapon_level() -> void:
	var fx: ElementFx = load("res://data/element_fx.tres")
	var count: int = fx.from_level.size()
	for list: PackedFloat32Array in [fx.slash_alpha, fx.hit_density, fx.mark_size, fx.mark_alpha, fx.mark_hold]:
		assert_eq(list.size(), count, "단계 수와 배열 길이가 같다")
	assert_eq([0, 4, 5, 9, 10, 15, 19, 20].map(fx.tier), [0, 0, 1, 1, 2, 3, 3, 4])
	var base: int = fx.tier(10)
	for list: PackedFloat32Array in [fx.slash_alpha, fx.hit_density, fx.mark_size, fx.mark_alpha, fx.mark_hold]:
		assert_eq(list[base], 1.0, "10강이 기준")
	assert_not_null(fx.shards)


func test_weak_weapon_leaves_no_mark_and_reduced_fx_caps_level() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	var pool: MarkPool = add_child_autofree(MarkPool.new())
	player.caster.mark_pool = pool
	var skill: SkillData = (load("res://data/skills/slash.tres") as SkillData).duplicate()
	skill.element = load("res://data/elements/fire.tres")
	var before: bool = SaveManager.get_setting("less_skill_fx")
	SaveManager.data["settings"]["less_skill_fx"] = false
	player.caster.effects.weapon_level = 0
	player.caster.leave_mark(skill, Vector2.ZERO, 24.0)
	assert_eq(pool.get_child_count(), 0, "0강은 자국 없음")
	player.caster.effects.weapon_level = 20
	assert_eq(player.caster.effects.fx_level(), 20)
	SaveManager.data["settings"]["less_skill_fx"] = true
	assert_eq(player.caster.effects.fx_level(), 10, "연출 줄이기는 10강 양까지")
	SaveManager.data["settings"]["less_skill_fx"] = before


func test_reused_hit_effect_returns_to_its_own_amount() -> void:
	var effect: BurstEffect = add_child_autofree((load("res://scenes/effects/fire_hit.tscn") as PackedScene).instantiate())
	var own: int = effect.amount
	var puff: int = (effect.get_node("Puff") as CPUParticles2D).amount
	effect.play(Vector2.ZERO, Vector2.ZERO, Color.WHITE, 1.0, 0.5)
	assert_eq(effect.amount, roundi(own * 0.5))
	effect.play(Vector2.ZERO, Vector2.ZERO, Color.WHITE, 1.0, 1.5)
	assert_eq(effect.amount, roundi(own * 1.5), "앞 배율에 겹쳐 곱하지 않는다")
	effect.play(Vector2.ZERO, Vector2.ZERO, Color.WHITE, 1.0)
	assert_eq(effect.amount, own)
	assert_eq((effect.get_node("Puff") as CPUParticles2D).amount, puff)


func test_element_slash_fades_out_at_the_end() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	var fx: SkillEffects = player.caster.effects
	fx.weapon_level = 10
	var skill: SkillData = (load("res://data/skills/slash.tres") as SkillData).duplicate()
	skill.element = load("res://data/elements/magma.tres")
	fx.play_slash(skill)
	for look: ElementData in skill.element.looks():
		assert_eq((look.slash_material as ShaderMaterial).get_shader_parameter("opacity"), 1.0, "처음엔 또렷")
	fx._shape_tween.custom_step(skill.motion_time * 0.75)
	for look: ElementData in skill.element.looks():
		assert_between(float((look.slash_material as ShaderMaterial).get_shader_parameter("opacity")), 0.05, 0.95, "뒤쪽에서 옅어지는 중")
	fx._shape_tween.custom_step(skill.motion_time)
	for look: ElementData in skill.element.looks():
		assert_almost_eq(float((look.slash_material as ShaderMaterial).get_shader_parameter("opacity")), 0.0, 0.001, "끝에는 투명")


func test_level_20_slash_throws_shards_and_level_10_does_not() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	var fx: SkillEffects = player.caster.effects
	var before: bool = SaveManager.get_setting("less_skill_fx")
	SaveManager.data["settings"]["less_skill_fx"] = false
	var skill: SkillData = (load("res://data/skills/slash.tres") as SkillData).duplicate()
	skill.element = load("res://data/elements/water.tres")
	fx.weapon_level = 10
	fx.play_slash(skill)
	assert_false(fx._swing_fx.has(fx.element_fx.shards), "10강은 조각 없음")
	fx.weapon_level = 20
	fx.play_slash(skill)
	SaveManager.data["settings"]["less_skill_fx"] = before
	var shards: CPUParticles2D = fx._swing_fx.get(fx.element_fx.shards)
	assert_not_null(shards)
	assert_eq(shards.get_parent(), fx.pivot, "베기와 함께 흐려지지 않게 조준 축에 단다")
	assert_true(shards.emitting)


func test_hit_particles_follow_weapon_level() -> void:
	var player: Player = add_child_autofree((load("res://scenes/player/player.tscn") as PackedScene).instantiate())
	var pool: EffectPool = add_child_autofree(EffectPool.new())
	player.caster.effect_pool = pool
	player.caster.hit_spark = null
	player.caster.hit_burst = null
	var enemy: Enemy = (load("res://scenes/enemies/enemy.tscn") as PackedScene).instantiate()
	enemy.data = load("res://data/enemies/charger.tres")
	add_child_autofree(enemy)
	var skill: SkillData = (load("res://data/skills/slash.tres") as SkillData).duplicate()
	skill.element = load("res://data/elements/lightning.tres")
	player.caster.effects.weapon_level = 0
	player.caster._hit.hit(enemy, skill)
	var spark: BurstEffect = pool.get_child(0)
	assert_eq(spark.amount, 11, "0강은 22개의 절반")
	var arcs: LightningArcs = spark.get_node("Arcs")
	assert_eq(arcs._cores.filter(func(l: Line2D) -> bool: return l.visible).size(), 2, "번개 줄기도 4개의 절반")
	spark.play(Vector2.ZERO, Vector2.ZERO, Color.WHITE, 1.0)
	assert_eq(arcs._cores.filter(func(l: Line2D) -> bool: return l.visible).size(), 4, "다시 쓰면 원래 수")
