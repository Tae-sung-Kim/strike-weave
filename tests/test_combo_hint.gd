extends GutTest
# 콤보 미리 알림: 시작 스킬, 표시와 실제 타격 배율이 같은지, 스킬 칸 빛, 고리 시간.

const RUN: RunData = preload("res://data/waves/run_default.tres")

var _saved_path: String


func before_each() -> void:
	_saved_path = SaveManager.save_path
	SaveManager.save_path = "user://test_combo_hint.json"
	SaveManager.data = SaveData.defaults()


func after_each() -> void:
	SaveManager.save_path = _saved_path


func test_new_save_starts_with_a_combo_and_equip_screen_shows_it() -> void:
	var ids: Array = RunLoadout.saved_or_start(RUN, RUN.weapons[0], 5).map(func(e: Dictionary) -> String: return e["skill"])
	assert_eq(ids, ["slash", "thrust", "sword_wave", "", ""])
	SaveManager.data["loadouts"][SaveManager._loadout_key()] = [{"skill": "guard", "rune": ""}]
	ids = RunLoadout.saved_or_start(RUN, RUN.weapons[0], 5).map(func(e: Dictionary) -> String: return e["skill"])
	assert_eq(ids, ["guard", "", "", "", ""], "저장한 장착은 그대로")


func test_hints_match_the_real_hit() -> void:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	await wait_physics_frames(2)
	var hint: ComboHint
	for child in arena.get_children():
		if child is ComboHint:
			hint = child
	var player: Player = arena.player
	var slash: SkillData = load("res://data/skills/slash.tres")
	var thrust: SkillData = load("res://data/skills/thrust.tres")
	var guard: SkillData = load("res://data/skills/guard.tres")
	player.skills = [slash, thrust, null, guard] as Array[SkillData]
	var near: Enemy = arena.pool.acquire(load("res://data/enemies/tank.tres"), player.global_position + Vector2(60, 0), player)
	var far: Enemy = arena.pool.acquire(load("res://data/enemies/tank.tres"), player.global_position + Vector2(-90, 0), player)
	hint.set_process(false)
	player.set_physics_process(false)
	player.caster.aim_point = near.global_position
	hint.refresh()
	assert_eq(hint._target, near, "커서에 가까운 적")
	assert_eq(hint._hints, PackedInt32Array([0, 0, 0, 0]), "아직 안 맞은 적")
	assert_eq(hint.time_ratio(), 0.0)
	player.caster._hit.hit(near, slash)
	hint.refresh()
	assert_eq(hint._hints, PackedInt32Array([0, 1, 0, 0]), "베기 다음은 찌르기가 보너스")
	assert_almost_eq(hint.time_ratio(), 1.0, 0.05)
	var expected: float = player.caster.combo_on(near, thrust)["multiplier"]
	watch_signals(Events)
	player.caster._hit.hit(near, thrust)
	assert_almost_eq(get_signal_parameters(Events, "combo_landed")[0], expected, 0.001, "표시와 실제가 같음")
	near.last_skill_tags = [&"thrust"]
	near._status.clear()
	hint.refresh()
	assert_eq(hint._hints[0], -1, "찌르기 다음 베기는 감소")
	player.caster.aim_point = far.global_position
	hint.refresh()
	assert_eq(hint._target, far)
	assert_eq(hint._hints[1], 0)


func test_slot_glows_only_when_ready() -> void:
	var bar: SkillSlotBar = SkillSlotBar.new()
	add_child_autofree(bar)
	bar.build([load("res://data/skills/slash.tres"), load("res://data/skills/thrust.tres")] as Array[SkillData])
	bar.set_hints(PackedInt32Array([-1, 1, 0]))
	bar._process(0.01)
	assert_true(bar._glows[0].visible)
	assert_true(bar._glows[1].visible)
	assert_false(bar._glows[2].visible)
	bar.start_cooldown(1, 3.0)
	bar._process(0.01)
	assert_false(bar._glows[1].visible, "쿨타임 중에는 안 빛남")


## 새 세이브의 첫 적: 순서를 맞추면 두 방, 틀리면 안 죽는다(콤보를 쓸 이유).
func test_first_enemy_dies_in_two_hits_only_with_the_combo() -> void:
	var arena: Arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	await wait_physics_frames(2)
	# 방과 같은 속성 적은 체력을 더 받는다(무작위 방). 기본 체력만 본다.
	arena.pool.zone = null
	arena.pool.terrain = null
	var player: Player = arena.player
	player.set_physics_process(false)
	var slash: SkillData = load("res://data/skills/slash.tres")
	var thrust: SkillData = load("res://data/skills/thrust.tres")
	for id in ["charger", "fire_charger", "water_charger", "lightning_charger", "wind_charger", "earth_charger", "poison_charger"]:
		var right: Enemy = arena.pool.acquire(load("res://data/enemies/%s.tres" % id), player.global_position + Vector2(60, 0), player)
		player.caster._hit.hit(right, slash)
		player.caster._hit.hit(right, thrust)
		assert_true(right.is_dead(), "%s: 베기 → 찌르기는 두 방" % id)
		var wrong: Enemy = arena.pool.acquire(load("res://data/enemies/%s.tres" % id), player.global_position + Vector2(60, 0), player)
		player.caster._hit.hit(wrong, thrust)
		player.caster._hit.hit(wrong, slash)
		assert_false(wrong.is_dead(), "%s: 찌르기 → 베기는 안 죽음" % id)
