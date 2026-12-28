extends GutTest
# 데이터 규칙: data/skills의 원거리 스킬은 투사체 씬이 있고 날아가는 시간(사거리 ÷ 속도)이 1초 이하(GDD).

const DIR: String = "res://data/skills/"


func _ranged_skills() -> Array[SkillData]:
	var out: Array[SkillData] = []
	for file in DirAccess.get_files_at(DIR):
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var res: Resource = load(DIR + file.trim_suffix(".remap"))
		var skill: SkillData = res as SkillData
		if skill != null and skill.range_type == SkillData.RangeType.RANGED:
			out.append(skill)
	return out


func test_has_ranged_skills() -> void:
	assert_gt(_ranged_skills().size(), 0)


func test_ranged_flight_time_and_scene() -> void:
	for s in _ranged_skills():
		if s.action == SkillData.Action.RAIN or s.cast_range > 0.0:
			continue  # 떨어지는 공격은 투사체 없음(아래 시험)
		assert_not_null(s.projectile_scene, "%s 투사체 씬" % s.id)
		assert_gt(s.projectile_speed, 0.0, "%s 속도" % s.id)
		assert_lte(s.projectile_range / s.projectile_speed, 1.0, "%s 날아가는 시간 ≤ 1초" % s.id)


func test_slam_then_thrust_rule() -> void:
	var table: ComboTable = load(DIR + "combo_table.tres")
	var strong: Array[StringName] = [&"smash"]
	var thrust: Array[StringName] = [&"thrust"]
	assert_almost_eq(SkillCombo.sequence_multiplier(strong, thrust, 0.0, table), 1.4, 0.0001, "강타 → 찌르기")


func test_rain_skills_fall_within_a_second() -> void:
	var found: int = 0
	for s in _ranged_skills():
		if s.action != SkillData.Action.RAIN:
			continue
		found += 1
		assert_gt(s.rain_count, 0, "%s 기본 낙하 수" % s.id)
		assert_gt(s.area, 0.0, "%s 폭발 반지름" % s.id)
		assert_lte(s.rain_delay + s.rain_interval * (s.rain_count + s.combo_extra_count), 1.5, "%s 다 떨어지는 시간" % s.id)
		assert_lte(s.combo_damage_scale, 1.0, "%s 개수가 늘면 개당 대미지는 같거나 낮춘다" % s.id)
	assert_gt(found, 1, "메테오·화살비")


func test_new_weapon_skills_data() -> void:
	var volley: SkillData = load("res://data/skills/volley.tres")
	assert_eq(volley.multi_shot, 3, "일제 사격은 3발")
	assert_true(volley.weapon_types.has(WeaponData.WeaponType.BOW))
	assert_eq((load("res://data/skills/magic_lance.tres") as SkillData).pierce_count, 3)
	var burst: SkillData = load("res://data/skills/arcane_burst.tres")
	assert_eq(burst.action, SkillData.Action.SLAM)
	assert_true(burst.weapon_types.has(WeaponData.WeaponType.STAFF))
	assert_eq((load("res://data/skills/bleed_arrow.tres") as SkillData).effects.size(), 1, "출혈")
	for id in ["arcane_burst", "bleed_arrow"]:
		var s: SkillData = load("res://data/skills/%s.tres" % id)
		assert_true(s.unlock_cost >= 250 and s.unlock_cost <= 400, "%s 해금 가격 범위" % id)


func test_unlock_price_rises_with_unlocked_count() -> void:
	var s: SkillData = SkillData.new()
	s.unlock_cost = 200
	assert_eq(SkillUnlock.price(s, [], 0.1), 200)
	assert_eq(SkillUnlock.price(s, ["a", "b", "c", "d", "e"], 0.1), 300, "5개 해금 후 +50%")
	assert_eq(SkillUnlock.price(s, ["a", "b", "c"], 0.0), 200, "step 0이면 고정")
	assert_false(SkillUnlock.can_unlock(299, s, ["a", "b", "c", "d", "e"], 0.1))
	assert_true(SkillUnlock.can_unlock(300, s, ["a", "b", "c", "d", "e"], 0.1))


func test_unlock_price_is_capped() -> void:
	var s: SkillData = SkillData.new()
	s.unlock_cost = 100
	var many: Array = []
	for i in 40:
		many.append("s%d" % i)
	assert_eq(SkillUnlock.price(s, many, 0.1, 2.5), 250, "상한 2.5배")
	assert_eq(SkillUnlock.price(s, many, 0.1), 500, "상한 없으면 계속 오름")


func test_every_weapon_has_at_least_five_new_base_skills_and_ids_are_unique() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	var ids: Dictionary = {}
	var base: Dictionary = {}
	for s in run.skill_pool:
		assert_false(ids.has(s.id), "id 중복 %s" % s.id)
		ids[s.id] = true
		assert_ne(tr(s.display_name), s.display_name, "%s 이름 번역" % s.id)
		if not s.fused:
			for t in s.weapon_types:
				base[t] = base.get(t, 0) + 1
	for t in WeaponData.WeaponType.values():
		assert_gte(base.get(t, 0), 8 if t >= WeaponData.WeaponType.BATTLE_MAGE else 12, "무기 %d 기본 스킬 수" % t)


func test_new_melee_skills_have_their_own_shapes() -> void:
	var narrow: SkillData = load("res://data/skills/breaker_thrust.tres")
	var wide: SkillData = load("res://data/skills/cross_slash.tres")
	assert_lt(narrow.slash_half_angle_deg, wide.slash_half_angle_deg, "찌르기는 좁고 십자 베기는 넓다")
	assert_gt((load("res://data/skills/blade_dance.tres") as SkillData).spin_blades, 1)
	assert_eq((load("res://data/skills/slash.tres") as SkillData).slash_half_angle_deg, 0.0, "기존 스킬은 기본 모양")


func test_fall_skills_have_their_own_styles() -> void:
	assert_eq((load("res://data/skills/comet.tres") as SkillData).rain_style, SkillData.RainStyle.COMET)
	assert_eq((load("res://data/skills/starfall.tres") as SkillData).rain_style, SkillData.RainStyle.STAR)
	assert_eq((load("res://data/skills/meteor.tres") as SkillData).rain_style, SkillData.RainStyle.ROCK, "기존 스킬은 기본 돌")


## 지팡이·활과 그 합성 무기는 원거리 무기: 때리는 스킬은 모두 멀리서 맞는다(막기는 방어라 뺀다).
func test_ranged_weapon_attacks_are_ranged() -> void:
	for s in LoadoutSetup.all_skills(load("res://data/waves/run_default.tres")):
		if s.action != SkillData.Action.BLOCK and [WeaponData.WeaponType.STAFF, WeaponData.WeaponType.BOW, WeaponData.WeaponType.SCEPTER, WeaponData.WeaponType.SNIPER].any(s.usable_with):
			assert_eq(s.range_type, SkillData.RangeType.RANGED, s.id)


func test_cast_range_slam_lands_at_the_cursor() -> void:
	var saved: String = SaveManager.save_path
	SaveManager.save_path = "user://test_skill_rules.json"
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	# 무작위 기둥이 폭발 자리와 적 사이를 가리면 안 맞는 것이 정상이라 기둥 없이 본다.
	arena.obstacles = null
	add_child_autofree(arena)
	await wait_physics_frames(2)
	arena.set_physics_process(false)
	arena.pool.terrain = null
	var player: Player = arena.player
	player.set_physics_process(false)
	var at: Vector2 = player.global_position
	var far: Enemy = arena.pool.acquire(load("res://data/enemies/tank.tres"), at + Vector2(100, 0), player)
	var near: Enemy = arena.pool.acquire(load("res://data/enemies/tank.tres"), at + Vector2(-30, 0), player)
	for e in [far, near]:
		e.set_physics_process(false)
	await wait_physics_frames(2)
	player.caster.aim_point = far.global_position
	player.caster.use(load("res://data/skills/mana_pulse.tres"), 0.0)
	player.caster._slam_left = 0.0
	player.caster._do_slam()
	assert_eq(far.last_skill_tags, [&"magic", &"area"] as Array[StringName], "커서 자리의 적")
	assert_true(near.last_skill_tags.is_empty(), "내 옆의 적은 안 맞음")
	# 적 뒤쪽에 터져도 내 쪽으로 끌려오지 않는다.
	far._knockback = Vector2.ZERO
	player.caster.aim_point = far.global_position + Vector2(20, 0)
	player.caster.use(load("res://data/skills/mana_pulse.tres"), 0.0)
	player.caster._slam_left = 0.0
	player.caster._do_slam()
	assert_gt(far._knockback.x, 0.0, "바깥으로 밀림")
	player.caster.aim_point = at + Vector2(900, 0)
	player.caster.use(load("res://data/skills/mana_pulse.tres"), 0.0)
	assert_almost_eq(player.caster._slam_at.distance_to(at), 200.0, 0.1, "사거리까지만")
	player.global_position = player.caster.rain.bounds.end
	player.caster.aim_point = player.global_position + Vector2(900, 900)
	player.caster.use(load("res://data/skills/mana_pulse.tres"), 0.0)
	assert_almost_eq(player.caster._slam_at, player.caster.rain.bounds.end, Vector2.ONE, "방 밖에는 안 터짐")
	SaveManager.save_path = saved
