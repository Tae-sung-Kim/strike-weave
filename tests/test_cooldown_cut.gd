extends GutTest
# 순서 콤보를 맞히면 방금 쓴 스킬을 뺀 나머지 스킬 쿨타임이 줄어든다(한 번 쓸 때 한 번).

const SLASH: SkillData = preload("res://data/skills/slash.tres")
const THRUST: SkillData = preload("res://data/skills/thrust.tres")
const WAVE: SkillData = preload("res://data/skills/sword_wave.tres")

var _saved_path: String
var arena: Arena
var player: Player


func before_each() -> void:
	_saved_path = SaveManager.save_path
	SaveManager.save_path = "user://test_cooldown_cut.json"
	SaveManager.data = SaveData.defaults()
	arena = load("res://scenes/arena/arena.tscn").instantiate()
	add_child_autofree(arena)
	await wait_physics_frames(2)
	arena.set_physics_process(false)
	player = arena.player
	player.set_physics_process(false)
	Events.skill_slots_changed.emit([SLASH, THRUST, WAVE, null, null] as Array[SkillData])
	player._cooldowns.assign([5.0, 5.0, 0.5, 0.0, 0.0])
	watch_signals(Events)


func after_each() -> void:
	SaveManager.save_path = _saved_path


func _enemy(id: String = "tank") -> Enemy:
	var enemy: Enemy = arena.pool.acquire(load("res://data/enemies/%s.tres" % id), player.global_position + Vector2(20, 0), player)
	enemy.set_physics_process(false)
	return enemy


func test_good_order_cuts_the_other_skills_once_per_use() -> void:
	var cut: float = player.combo_table.bonus_cooldown_ratio
	assert_eq(cut, 0.3)
	var first: Enemy = _enemy()
	var second: Enemy = _enemy()
	player.caster._can_cut = {SLASH: {}, THRUST: {}}
	player.caster._hit.hit(first, SLASH)
	player.caster._hit.hit(second, SLASH)
	assert_signal_not_emitted(Events, "cooldowns_cut", "첫 타는 콤보가 아님")
	player.caster._hit.hit(first, THRUST)
	player.caster._hit.hit(second, THRUST)
	assert_signal_emit_count(Events, "cooldowns_cut", 1, "두 마리를 맞혀도 한 번")
	assert_almost_eq(player._cooldowns[0], 5.0 - SLASH.cooldown * cut, 0.001, "각자 전체 쿨타임의 비율만큼")
	assert_eq(player._cooldowns[1], 5.0, "방금 쓴 찌르기는 그대로")
	assert_eq(player._cooldowns[2], 0.0, "0 아래로는 안 감")


func test_bad_order_and_affinity_alone_do_not_cut() -> void:
	var enemy: Enemy = _enemy()
	player.caster._can_cut = {SLASH: {}, THRUST: {}}
	player.caster._hit.hit(enemy, THRUST)
	player.caster._hit.hit(enemy, SLASH)
	assert_signal_not_emitted(Events, "cooldowns_cut", "찌르기 → 베기는 감소")
	# 상성만 유리한 첫 타(번개 적에게 불).
	var fire: SkillData = SLASH.with_element(load("res://data/elements/fire.tres"))
	var foe: Enemy = _enemy("lightning_charger")
	var info: Dictionary = player.caster.combo_on(foe, fire)
	assert_gt(info["multiplier"], 1.0)
	assert_false(info["good"])


func test_using_a_skill_allows_a_new_cut() -> void:
	player.caster.use(THRUST, 0.0)
	assert_true(player.caster._can_cut.has(THRUST))


func test_slot_bar_follows_and_flashes() -> void:
	var bar: SkillSlotBar = SkillSlotBar.new()
	add_child_autofree(bar)
	bar.build([SLASH, THRUST, WAVE] as Array[SkillData])
	for i in 3:
		bar.start_cooldown(i, 5.0)
	bar._cooldown_left[2] = 1.5
	bar.start_cooldown(Player.SKILL_ACTIONS.size(), 4.0)
	bar.cut_cooldowns(0.4, THRUST)
	assert_almost_eq(bar._cooldown_left[0], 3.0, 0.001)
	assert_almost_eq(bar._cooldown_left[1], 5.0, 0.001, "방금 쓴 칸")
	assert_almost_eq(bar._cooldown_left[Player.SKILL_ACTIONS.size()], 4.0, 0.001, "회피는 그대로")
	assert_eq((bar._shades[0].get_parent() as Control).modulate, bar.cut_flash)
	bar._process(0.01)
	assert_eq(bar._cooldown_left[2], 0.0)
	assert_eq(bar._time_labels[2].text, "", "끝난 칸은 숫자가 지워짐")
	assert_eq(bar._shades[2].size.y, 0.0)


## 여러 번 떨어지는 스킬이 자기 첫 타격에 이어 맞아 혼자 쿨타임을 줄이면 안 된다.
func test_multi_hit_skill_does_not_combo_with_itself() -> void:
	var rain: SkillData = load("res://data/skills/storm_arrows.tres")
	var enemy: Enemy = _enemy()
	player.caster._can_cut = {rain: {}}
	player.caster._hit.hit(enemy, rain)
	assert_true(player.caster.combo_on(enemy, rain)["good"], "두 번째 낙하는 순서상 보너스")
	player.caster._hit.hit(enemy, rain)
	assert_signal_not_emitted(Events, "cooldowns_cut", "같은 시전은 세지 않음")
	# 다시 쓰면 앞 시전에 이어진 것으로 센다.
	player.caster._can_cut = {rain: {}}
	player.caster._hit.hit(enemy, rain)
	assert_signal_emit_count(Events, "cooldowns_cut", 1)


## 표시(스킬 칸)와 실제 쿨타임이 같이 줄어든다.
func test_bar_and_player_stay_in_step() -> void:
	var bar: SkillSlotBar = SkillSlotBar.new()
	add_child_autofree(bar)
	var skills: Array[SkillData] = [SLASH, THRUST, WAVE, null, null]
	bar.build(skills)
	for i in 3:
		player._cooldowns[i] = skills[i].cooldown
		bar.start_cooldown(i, skills[i].cooldown)
	Events.cooldowns_cut.connect(bar.cut_cooldowns)
	Events.cooldowns_cut.emit(player.combo_table.bonus_cooldown_ratio, THRUST)
	for i in 3:
		assert_almost_eq(bar._cooldown_left[i], player._cooldowns[i], 0.001, "칸 %d" % i)
	assert_almost_eq(player._cooldowns[2], WAVE.cooldown * (1.0 - player.combo_table.bonus_cooldown_ratio), 0.001)


## 한 번 쓴 스킬이 같은 적을 여러 번 맞히면 모두 첫 타의 순서 배율을 받는다(화면에 뜬 배율 = 실제).
func test_every_hit_of_one_cast_shares_the_order_multiplier() -> void:
	var volley: SkillData = load("res://data/skills/volley.tres")
	var pierce: SkillData = load("res://data/skills/pierce_arrow.tres")
	var rain: SkillData = load("res://data/skills/storm_arrows.tres")
	var enemy: Enemy = _enemy()
	player.caster._hit.hit(enemy, pierce)
	player.caster._cast_orders[volley] = {}
	for i in 3:
		player.caster._hit.hit(enemy, volley)
	var landed: Array = range(get_signal_emit_count(Events, "combo_landed")).map(func(i: int) -> float: return get_signal_parameters(Events, "combo_landed", i)[0])
	assert_eq(landed.map(func(m: float) -> int: return roundi(m * 10.0)), [7, 7, 7])
	# 첫 타가 순서와 상관없으면 자기 둘째 타에도 보너스가 없다.
	var fresh: Enemy = _enemy()
	player.caster._cast_orders[rain] = {}
	player.caster._hit.hit(fresh, rain)
	player.caster._hit.hit(fresh, rain)
	assert_signal_emit_count(Events, "combo_landed", 3)
	# 죽고 풀에서 다시 나온 적은 새 적이다.
	enemy.spawn_id += 1
	assert_eq(player.caster.cast_order(volley, enemy), 0.0)


func test_cut_waits_for_the_gap_but_damage_bonus_does_not() -> void:
	assert_eq(player.combo_table.bonus_cooldown_gap, 1.0)
	var now: float = RunManager._game_time
	for i in 3:
		var enemy: Enemy = _enemy()
		player.caster._can_cut = {THRUST: {}}
		player.caster._hit.hit(enemy, SLASH)
		player.caster._hit.hit(enemy, THRUST)
		RunManager._game_time += 0.5
	assert_signal_emit_count(Events, "combo_landed", 3, "배율은 매번")
	assert_signal_emit_count(Events, "cooldowns_cut", 2, "0초와 1초에만")
	RunManager._game_time = now


## 콤보로 넓어진 범위는 그림에도 보인다(판정 원과 같은 크기).
func test_boosted_area_is_drawn() -> void:
	var skill: SkillData = load("res://data/skills/mana_pulse.tres")
	player.caster.boost.area_mult = 1.2
	player.caster._slam_skill = skill
	player.caster._do_slam()
	assert_almost_eq(_reach(player.caster.effects._explosion), skill.area * 1.2, 0.5, "내려찍기")
	player.caster._dash_skill = skill
	player.caster._land()
	assert_almost_eq(_reach(player.caster.effects._explosion), skill.area * 1.2, 0.5, "도약 착지")
	player.caster._repeat_skill = load("res://data/skills/spin_slash.tres")
	player.caster._fire_repeat(0.0)
	var big: float = _reach(player.caster.effects.slash_effect)
	player.caster.boost.area_mult = 1.0
	player.caster._fire_repeat(0.0)
	assert_almost_eq(big, _reach(player.caster.effects.slash_effect) * 1.2, 0.5, "회전 베기")


func _reach(shape: Polygon2D) -> float:
	var out: float = 0.0
	for p in shape.polygon:
		out = maxf(out, p.length())
	return out
