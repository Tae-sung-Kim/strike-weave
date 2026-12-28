extends GutTest
# 업적: 달성 판정·진행도, 판 끝 기록, 판 중 기록(배율·반응), 보상 외형 잠금, 세이브 변환.

var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	SaveManager.data = SaveData.defaults()
	SaveManager.save_path = "user://test_achievements.json"


func after_each() -> void:
	DirAccess.remove_absolute("user://test_achievements.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func _def(stat: String, target: float, lower: bool = false) -> AchievementData:
	var d: AchievementData = AchievementData.new()
	d.stat = StringName(stat)
	d.target = target
	d.lower_is_better = lower
	return d


func test_list_is_valid() -> void:
	var ids: Dictionary = {}
	for a in Achievements.LIST.items:
		assert_false(ids.has(a.id), "id 중복")
		ids[a.id] = true
		assert_ne(tr(a.display_name), a.display_name, "번역 없음: %s" % a.display_name)
		assert_ne(tr(a.description), a.description, "번역 없음: %s" % a.description)
	assert_gt(ids.size(), 14)


func test_rules_done_and_progress() -> void:
	var stage: AchievementData = _def(AchievementRules.BEST_STAGE, 10.0)
	assert_false(AchievementRules.is_done(stage, {"best_stage": 9}, {}))
	assert_true(AchievementRules.is_done(stage, {"best_stage": 10}, {}))
	assert_almost_eq(AchievementRules.progress(stage, {"best_stage": 5}, {}), 0.5, 0.001)
	var fast: AchievementData = _def(AchievementRules.RUSH_TIME, 600.0, true)
	fast.min_tier = 5
	assert_false(AchievementRules.is_done(fast, {}, {}), "기록 없으면 미달성")
	assert_false(AchievementRules.is_done(fast, {"rush_time_0": 60.0, "rush_time_4": 300.0}, {}), "낮은 각성에서 빨리 깬 건 안 센다")
	assert_false(AchievementRules.is_done(fast, {"rush_time_5": 700.0}, {}))
	assert_true(AchievementRules.is_done(fast, {"rush_time_0": 60.0, "rush_time_7": 590.0}, {}), "더 높은 각성 기록도 센다")
	assert_eq(AchievementRules.progress_text(fast, {}, {}), "- / 10:00")
	var all: AchievementData = _def(AchievementRules.REACTIONS, 0.0)
	assert_false(AchievementRules.is_done(all, {"reactions": 23}, {"reactions": 24}))
	assert_true(AchievementRules.is_done(all, {"reactions": 24}, {"reactions": 24}))


func test_after_run_records_rush_and_early_fall() -> void:
	var s: Dictionary = AchievementRules.after_run({}, true, false, true, 3, 700.0, 50, 5)
	assert_eq(s["rush_clears"], 1)
	assert_eq(s["rush_tier"], 3)
	assert_eq(s["rush_time_3"], 700.0)
	s = AchievementRules.after_run(s, true, false, true, 1, 800.0, 20, 5)
	assert_eq(s["rush_time_1"], 800.0, "각성마다 따로")
	s = AchievementRules.after_run(s, true, false, true, 3, 900.0, 20, 5)
	assert_eq(s["rush_time_3"], 700.0, "더 느리면 그대로")
	assert_eq(s["rush_tier"], 3)
	assert_eq(s["run_kills"], 50)
	assert_false(s.has("early_fall"))
	s = AchievementRules.after_run(s, false, true, false, 0, 30.0, 1, 0)
	assert_eq(s["early_fall"], 1)


func test_live_combo_and_reaction_unlock() -> void:
	var got: Array = []
	Achievements.achieved.connect(func(d: AchievementData) -> void: got.append(d.id))
	Events.combo_landed.emit(2.0, Vector2.ZERO)
	assert_true(Achievements.is_done(&"mult_2"))
	assert_false(Achievements.is_done(&"mult_3"))
	Events.reaction_seen.emit("REACTION_STEAM")
	Events.reaction_seen.emit("REACTION_STEAM")
	assert_eq(SaveManager.data["achievements"]["reactions"].size(), 1, "같은 반응은 한 번")
	assert_true(got.has(&"mult_2"))


func test_record_run_unlocks_and_saves() -> void:
	var rush: GameMode = load("res://data/modes/boss_rush.tres")
	Achievements.record_run(rush, true, 0, 60.0, 10, 5)
	assert_true(Achievements.is_done(&"rush_clear"))
	assert_false(Achievements.is_done(&"rush_time_a3"), "기본 각성으로 1분 클리어는 시간 업적 아님")
	Achievements.record_run(rush, true, 3, 500.0, 10, 5)
	assert_true(Achievements.is_done(&"awaken_3"))
	assert_true(Achievements.is_done(&"rush_time_a3"))
	assert_false(Achievements.is_done(&"awaken_6"))
	assert_true(FileAccess.file_exists("user://test_achievements.json"))


func test_reward_look_locked_until_done() -> void:
	var crown: LookData = load("res://data/looks/crown.tres")
	assert_false(Achievements.look_unlocked(crown))
	SaveManager.data["achievements"]["done"].append(String(crown.achievement))
	assert_true(Achievements.look_unlocked(crown))
	assert_true(Achievements.look_unlocked(load("res://data/looks/short_hair.tres")), "업적·값 없는 외형은 늘 열림")
	assert_false(Achievements.look_unlocked(load("res://data/looks/hairpin.tres")), "판매 외형은 사야 열림")


func test_migrate_cleans_achievements() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 28
	old.erase("achievements")
	assert_eq(SaveData.migrate(old)["achievements"], {"done": [], "stats": {}, "reactions": [], "paid": []})
	old["achievements"] = {"done": ["a", "a", 3], "stats": {"best_mult": 2, "bad": "x", "neg": -1}, "reactions": "no"}
	assert_eq(SaveData.migrate(old)["achievements"], {"done": ["a"], "stats": {"best_mult": 2.0, "neg": 0.0}, "reactions": [], "paid": []})


func test_screen_opens() -> void:
	var screen: AchievementScreen = (load("res://scenes/ui/achievement_screen.tscn") as PackedScene).instantiate() as AchievementScreen
	add_child_autofree(screen)
	screen.open()
	assert_eq(screen.list.get_child_count(), Achievements.LIST.items.size())


func test_cumulative_stats_tracked() -> void:
	SaveManager.add_currency(500)
	SaveManager.add_currency(-200)
	assert_eq(Achievements.stats()["earned"], 500.0, "쓴 재화는 빼지 않는다")
	Achievements._on_enemy_died(null, Vector2.ZERO)
	Achievements._on_enemy_died(null, Vector2.ZERO)
	assert_eq(Achievements.stats()["total_kills"], 2.0)
	Achievements._process(1.5)
	assert_almost_eq(float(Achievements.stats()["play_time"]), 1.5, 0.001)
	var stage: GameMode = load("res://data/modes/stage.tres")
	Achievements.record_run(stage, false, 0, 10.0, 0, 3)
	assert_eq(Achievements.stats()["runs"], 1.0)


func test_fuse_and_items_count() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	SaveManager.add_currency(1000)
	SaveManager.data["accessories"] = [{"uid": 1, "id": "ring_power", "roll": 0.1, "opts": []}, {"uid": 2, "id": "ring_quick", "roll": 0.1, "opts": []}, {"uid": 3, "id": "ring_life", "roll": 0.1, "opts": []}]
	SaveManager.acc.fuse([1, 2, 3], run.accessories)
	assert_eq(Achievements.stats()["fusions"], 1.0)
	Achievements.check()
	assert_true(Achievements.is_done(&"fuse_1"))


func test_play_time_text() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")
	assert_eq(AchievementRules.value_text(AchievementRules.PLAY_TIME, 5400.0), "1.5시간")
	TranslationServer.set_locale(before)


func test_battle_and_hidden_tracking() -> void:
	var boss: EnemyData = EnemyData.new()
	boss.is_boss = true
	Achievements._on_arena_ready()
	Achievements._on_wave_started(0, 1, null)
	Achievements._hurt_in_wave = true
	Achievements._hp_ratio = 50 / 100.0
	Achievements._on_enemy_died(boss, Vector2.ZERO)
	assert_false(Achievements.is_done(&"no_hit_boss"), "맞았으면 안 됨")
	assert_false(Achievements.is_done(&"low_hp_boss"))
	Achievements._on_wave_started(1, 2, null)
	Achievements._hp_ratio = 8 / 100.0
	Achievements._on_enemy_died(boss, Vector2.ZERO)
	assert_true(Achievements.is_done(&"no_hit_boss"), "새 웨이브에서 안 맞고 잡음")
	assert_true(Achievements.is_done(&"low_hp_boss"))
	Achievements._skill_in_wave = true
	Achievements._on_wave_cleared(1)
	assert_false(Achievements.is_done(&"basic_only"), "스킬을 썼으면 안 됨")
	Achievements._on_wave_started(2, 3, null)
	Achievements._on_wave_cleared(2)
	assert_true(Achievements.is_done(&"basic_only"))


func test_run_reactions_and_dodges() -> void:
	Achievements._on_arena_ready()
	for i in 50:
		Events.reaction_seen.emit("REACTION_STEAM")
	assert_true(Achievements.is_done(&"run_reactions_50"))
	for i in 100:
		Achievements._on_perfect_dodge(Vector2.ZERO)
	Achievements.check()
	assert_true(Achievements.is_done(&"dodge_100"))


func test_no_gear_rush() -> void:
	var rush: GameMode = load("res://data/modes/boss_rush.tres")
	SaveManager.data["equipped_accessories"] = {"ring": 1}
	Achievements.record_run(rush, true, 0, 500.0, 10, 5)
	assert_false(Achievements.is_done(&"no_gear_rush"))
	SaveManager.data["equipped_accessories"] = {}
	Achievements.record_run(rush, true, 0, 500.0, 10, 5)
	assert_true(Achievements.is_done(&"no_gear_rush"))


func test_perfect_dodge_only_when_attack_would_hit_during_dodge() -> void:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(player)
	var got: Array = []
	var on_dodge: Callable = func(_at: Vector2) -> void: got.append(1)
	Events.perfect_dodge.connect(on_dodge)
	var hp: PlayerHealth = player.health
	hp.grant_invuln(0.2)
	assert_eq(hp.take_hit(5, Vector2.ZERO), PlayerHealth.HitResult.IGNORED)
	assert_eq(got.size(), 0, "회피가 아닌 무적(피격 후 등)은 완벽 회피 아님")
	hp.start_dodge_window(0.2)
	hp.take_hit(5, Vector2.ZERO)
	hp.take_hit(5, Vector2.ZERO)
	assert_eq(got.size(), 1, "회피 중 맞을 뻔함 = 완벽 회피, 한 번만")
	hp.start_dodge_window(0.2)
	assert_eq(got.size(), 1, "공격이 없으면 그냥 회피")
	Events.perfect_dodge.disconnect(on_dodge)


func test_trophy_pickup_shows_toast() -> void:
	var trophy: AccessoryData = AccessoryData.new()
	trophy.boss_trophy = true
	trophy.display_name = "X"
	var before: int = Achievements._toast._queue.size() + (1 if Achievements._toast._busy else 0)
	Achievements._on_loot_picked(AccessoryData.new())
	Achievements._on_loot_picked(trophy)
	var after: int = Achievements._toast._queue.size() + (1 if Achievements._toast._busy else 0)
	assert_eq(after, before + 1, "전리품만 알림")


func test_after_endless_records_from_one_kills_and_early() -> void:
	var s: Dictionary = AchievementRules.after_endless({}, 1, 0, 12, true)
	assert_eq(int(s[AchievementRules.ENDLESS_EARLY]), 1, "1단계에서 쓰러짐")
	s = AchievementRules.after_endless(s, 11, 25, 600, true)
	assert_eq(int(s.get(AchievementRules.ENDLESS_FROM_ONE, 0)), 0, "체크포인트 시작은 1단계부터 기록에 안 들어감")
	assert_eq(int(s[AchievementRules.ENDLESS_KILLS]), 600)
	s = AchievementRules.after_endless(s, 1, 31, 5, false)
	assert_eq(int(s[AchievementRules.ENDLESS_FROM_ONE]), 31)
	assert_eq(int(s[AchievementRules.ENDLESS_RUNS]), 3)
	var quit: Dictionary = AchievementRules.after_endless({}, 1, 0, 0, false)
	assert_false(quit.has(AchievementRules.ENDLESS_EARLY), "나가기는 쓰러짐이 아님")
	var timed_out: Dictionary = AchievementRules.after_endless({}, 1, 0, 3, false)
	assert_false(timed_out.has(AchievementRules.ENDLESS_EARLY), "시간 초과로 넘긴 뒤 쓰러짐은 1단계가 아님")


func test_currency_reward_paid_once() -> void:
	var before: int = SaveManager.data["currency"]
	Achievements.record_endless(1, 0, 0, false)
	assert_true(Achievements.is_done(&"endless_first"))
	assert_eq(SaveManager.data["currency"], before + 300, "첫 판 업적 재화")
	Achievements.record_endless(1, 0, 0, false)
	assert_eq(SaveManager.data["currency"], before + 300, "두 번 주지 않음")


func test_endless_best_comes_from_save() -> void:
	SaveManager.data["weapon_stages"]["sword"] = {"unlocked": 11, "endless_best": 20}
	assert_eq(int(Achievements.stats()[AchievementRules.ENDLESS_BEST]), 20)
	Achievements.check()
	assert_true(Achievements.is_done(&"endless_15"))
	assert_false(Achievements.is_done(&"endless_30"))


func test_old_save_gets_past_rewards_once() -> void:
	SaveManager.data["achievements"]["done"].append_array(["stage_10", "early_fall"])
	var before: int = SaveManager.data["currency"]
	Achievements.check()
	assert_eq(SaveManager.data["currency"], before + 100 + 50, "이미 달성한 업적 재화를 소급")
	assert_true(SaveManager.data["achievements"]["paid"].has("stage_10"))
	Achievements.check()
	assert_eq(SaveManager.data["currency"], before + 150, "다시 주지 않음")


func test_v34_save_starts_with_nothing_paid() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 34
	old["achievements"] = {"done": ["stage_10", "endless_first"], "stats": {}, "reactions": []}
	assert_eq(SaveData.migrate(old)["achievements"]["paid"], ["endless_first"], "v34 무한 업적은 이미 받음, 나머지는 소급")


func test_screen_tabs_and_detail() -> void:
	SaveManager.data["achievements"]["done"] = []
	var screen: AchievementScreen = (load("res://scenes/ui/achievement_screen.tscn") as PackedScene).instantiate() as AchievementScreen
	add_child_autofree(screen)
	screen.open()
	assert_true((screen.list.get_child(0) as Button).button_pressed, "첫 칸이 골라져 설명이 보인다")
	var before: Node = screen._detail.get_child(0)
	(screen.list.get_child(5) as Button).grab_focus()
	assert_ne(screen._detail.get_child(0), before, "칸을 옮기면 설명이 바뀐다")
	assert_eq(screen._detail.get_child_count(), 1)
	var done: int = Achievements.LIST.items.filter(func(d: AchievementData) -> bool: return Achievements.is_done(d.id)).size()
	screen._tabs.current_tab = AchievementScreen.Tab.DONE
	assert_eq(screen.list.get_child_count(), done)
	assert_eq(screen._detail.get_child_count(), 1, "비어 있어도 안내 글자")
	screen._tabs.current_tab = AchievementScreen.Tab.LEFT
	assert_eq(screen.list.get_child_count(), Achievements.LIST.items.size() - done)


func test_weapon_15_is_reached_before_max_and_unlocks_star_skin() -> void:
	var weapon: WeaponData = Achievements.run.weapons[0]
	var star: LookData = load("res://data/looks/skin_star.tres")
	SaveManager.data["weapon_levels"][String(weapon.id)] = 14
	Achievements.check()
	assert_false(Achievements.look_unlocked(star))
	SaveManager.data["weapon_levels"][String(weapon.id)] = 15
	Achievements.check()
	assert_true(Achievements.is_done(&"weapon_15"))
	assert_false(Achievements.is_done(&"weapon_max"), "최대는 20강")
	assert_true(Achievements.look_unlocked(star), "별빛 날이 열린다")


func test_quest_count_survives_save_round_trip() -> void:
	SaveManager.data["achievements"]["stats"][AchievementRules.QUESTS_DONE] = 10.0
	SaveManager.data["selected_look"]["outfit"] = "outfit_noble"
	var back: Dictionary = SaveData.migrate(SaveData.parse(SaveData.stringify(SaveManager.data)))
	assert_eq(back["achievements"]["stats"].get(AchievementRules.QUESTS_DONE), 10.0)
	assert_eq(back["selected_look"]["outfit"], "outfit_noble", "고른 의상이 저장된다")
