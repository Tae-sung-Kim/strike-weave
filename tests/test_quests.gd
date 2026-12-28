extends GutTest
# 의뢰: 낀 스킬로 깰 수 있는 것만 나오기, 세기, 보상, 다시 뽑기 규칙.

const RUN: RunData = preload("res://data/waves/run_default.tres")
const TABLE: ComboTable = preload("res://data/skills/combo_table.tres")
const STAGE: GameMode = preload("res://data/modes/stage.tres")
const RUSH: GameMode = preload("res://data/modes/boss_rush.tres")

var _saved: Dictionary
var _path: String
var _q: RunQuests


func before_each() -> void:
	_saved = SaveManager.data
	_path = SaveManager.save_path
	SaveManager.save_path = "user://zz_test_quests.dat"
	SaveManager.data = SaveData.defaults()
	SaveManager.data["weapon_stages"] = SaveData.migrate({"version": 37, "weapon_stages": {"default": {"unlocked": 5}}})["weapon_stages"]
	_q = RunQuests.new()


func after_each() -> void:
	SaveManager.data = _saved
	SaveManager.save_path = _path
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("zz_test_quests"):
			DirAccess.remove_absolute("user://" + f)


func _slots(elements: Array) -> Array[SkillData]:
	var out: Array[SkillData] = []
	for id: String in elements:
		var skill: SkillData = SkillData.new()
		skill.tags = [&"area"] as Array[StringName]
		skill.element = load("res://data/elements/%s.tres" % id) if id != "" else null
		out.append(skill)
	return out


func _can(id: StringName, slots: Array[SkillData], distance: int = 9) -> bool:
	return QuestRules.feasible(RunQuests.LIST.find(id), slots, TABLE, distance, RunQuests.LIST.boss_within)


func _prepare(start: int = 1) -> bool:
	return _q.prepare(STAGE, _slots(["ice", "fire"]), RUN.start_skills, RUN, TABLE, start)


func test_only_feasible_quests() -> void:
	assert_true(_can(&"melt", _slots(["ice", "fire"])))
	assert_true(_can(&"melt", _slots(["fire", "water"])), "물도 차갑게 한다(물 → 불 = 융해)")
	assert_false(_can(&"melt", _slots(["fire", "lightning"])))
	assert_true(_can(&"any_reaction", _slots(["fire", "water"])))
	assert_false(_can(&"any_reaction", _slots(["", ""])))
	assert_true(_can(&"combo", _slots(["ice", "fire"])))
	assert_false(_can(&"combo", _slots(["", ""])))
	assert_true(_can(&"ground", _slots(["ice"])))
	assert_false(_can(&"ground", _slots(["", "wind"])))
	assert_true(_can(&"boss_no_basic", _slots(["ice"]), 0))
	assert_false(_can(&"boss_no_basic", _slots(["ice"]), 9))
	assert_true(_can(&"slam", _slots([])))


func test_offers_change_only_after_completing_one() -> void:
	assert_true(_prepare())
	var first: Array = _q.offers().duplicate(true)
	assert_eq(first.size(), 3)
	assert_true(_prepare(), "아직 안 골랐으면 다시 묻는다")
	assert_eq(_q.offers(), first, "껐다 켜도 같은 의뢰")
	# 두 번 세도 안 깨지는 의뢰를 고른다(제안은 무작위).
	var long: Array = first.filter(func(o: Dictionary) -> bool: return RunQuests.LIST.find(o["id"]).target > 2)
	_q.choose(long[0]["id"])
	_q.begin(STAGE, RUN)
	_q._add(_q.quest.kind)
	_q._add(_q.quest.kind)
	assert_false(_q.finish()["done"])
	assert_false(_prepare(), "못 깼으면 고른 의뢰 그대로")
	_q.begin(STAGE, RUN)
	assert_eq(_q.count, 2, "다시 하기를 해도 횟수가 이어진다")
	_q.finish()
	_q.forget_skip()
	assert_false(_prepare(), "메인에서 시작해도 고른 의뢰 그대로")
	_q.begin(STAGE, RUN)
	assert_eq(_q.count, 2)
	_q.cancel()
	assert_true(_prepare(), "취소해야 다시 고른다")
	assert_eq(_q.offers(), first, "같은 제안에서")
	_q.choose(first[1]["id"])
	_q.begin(STAGE, RUN)
	_q.done = true
	_q.finish()
	assert_eq(SaveManager.data["quests"]["offers"], [], "깨면 새 의뢰")


func test_cancel_drops_the_quest_but_keeps_the_offers() -> void:
	_prepare()
	var first: Array = _q.offers().duplicate(true)
	_q.choose(first[0]["id"])
	_q.begin(STAGE, RUN)
	watch_signals(Events)
	_q.cancel()
	assert_null(_q.quest)
	assert_signal_emitted_with_parameters(Events, "quest_progressed", [null, 0, false])
	assert_true(_q.finish().is_empty(), "결과 화면에 의뢰 줄 없음")
	assert_true(_prepare(), "다음 시작 때 다시 고른다")
	assert_eq(_q.offers(), first)
	_q.choose(first[0]["id"])
	_q.begin(STAGE, RUN)
	_q.done = true
	_q.cancel()
	assert_not_null(_q.quest, "이미 깬 의뢰는 취소 안 됨")


func test_easy_quests_pay_currency() -> void:
	for q in RunQuests.LIST.items:
		assert_eq(q.reward != QuestData.Reward.CURRENCY, q.id in [&"clean_stage", &"boss_no_basic"], "룬·조각은 어려운 의뢰만 %s" % q.id)
	var before: int = SaveManager.get_currency()
	var key: String = _q._roll_reward(RunQuests.LIST.find(&"dodge"), RUN.start_skills, RUN)
	_begin("dodge", key)
	for i in 6:
		Events.perfect_dodge.emit(Vector2.ZERO)
	_q.finish()
	assert_eq(SaveManager.get_currency() - before, RunQuests.LIST.currency_reward)
	assert_true(QuestDialog.reward_text(key, RUN).contains("100"))
	assert_false(RunQuests._valid_reward("currency:-5", RUN), "이상한 값은 버린다")


## 보스 러시도 의뢰가 있다(2026-12-28 사용자).
func test_offered_in_boss_rush_but_not_before_first_clear() -> void:
	assert_true(_q.prepare(RUSH, _slots(["ice", "fire"]), RUN.start_skills, RUN, TABLE, 1))
	for i in 30:
		SaveManager.data["quests"] = {"offers": [], "choice": "", "count": 0}
		_q.prepare(RUSH, _slots(["ice", "fire"]), RUN.start_skills, RUN, TABLE, 1)
		for o in _q.offers():
			assert_false(o["id"] in ["ground", "slam"], "보스 러시에서 못 깨는 의뢰는 안 나온다")
	SaveManager.data["weapon_stages"] = {}
	assert_false(_prepare())


func _begin(id: String, reward: String) -> void:
	SaveManager.data["quests"] = {"offers": [{"id": id, "reward": reward}], "choice": id, "count": 0}
	_q.connect_events()
	_q.begin(STAGE, RUN)


func test_counts_and_pays_once() -> void:
	var rune: ElementData = RUN.drop_runes[0]
	_begin("slam", "rune:" + String(rune.id))
	for i in 9:
		Events.enemy_slammed.emit()
	assert_false(_q.done)
	Events.ground_reacted.emit()
	assert_eq(_q.count, 9, "다른 일은 안 센다")
	Events.enemy_slammed.emit()
	assert_true(_q.done)
	var result: Dictionary = _q.finish()
	assert_true(result["done"])
	assert_eq(SaveManager.stash_count("runes", rune.id), 1)
	assert_true(_q.finish().is_empty())
	assert_eq(SaveManager.stash_count("runes", rune.id), 1, "한 번만")
	assert_eq(SaveManager.data["quests"]["offers"], [])


func test_swapping_skills_does_not_reroll() -> void:
	_prepare()
	var first: Array = _q.offers().duplicate(true)
	_q.prepare(STAGE, _slots(["", ""]), RUN.start_skills, RUN, TABLE, 1)
	_q.choose(RunQuests.SKIP)
	_prepare()
	for o: Dictionary in first:
		assert_true(o in SaveManager.data["quests"]["offers"], "처음 제안과 보상이 그대로 %s" % o)


func test_reward_is_banked_when_going_on_and_not_paid_again() -> void:
	var rune: ElementData = RUN.drop_runes[0]
	_begin("slam", "rune:" + String(rune.id))
	for i in 10:
		Events.enemy_slammed.emit()
	_q.pay()
	assert_eq(SaveManager.stash_count("runes", rune.id), 1)
	assert_true(_q.finish()["done"], "결과 화면에는 완료로 보인다")
	assert_eq(SaveManager.data["achievements"]["stats"].get(AchievementRules.QUESTS_DONE, 0.0), 1.0, "깬 의뢰는 업적 기록에 한 번만 센다")
	assert_eq(SaveManager.stash_count("runes", rune.id), 1)


func test_failed_quest_pays_nothing() -> void:
	_begin("slam", "rune:" + String(RUN.drop_runes[0].id))
	Events.enemy_slammed.emit()
	assert_false(_q.finish()["done"])
	assert_eq(SaveManager.stash_count("runes", RUN.drop_runes[0].id), 0)


func test_boss_quest_needs_no_basic_attack_in_that_stage() -> void:
	var boss: EnemyData = load("res://data/enemies/boss.tres")
	_begin("boss_no_basic", "rune:" + String(RUN.drop_runes[0].id))
	_q._on_wave_started(9, 0, null)
	_q._basic_used = true
	_q._add(QuestData.Kind.BOSS_NO_BASIC, boss.is_boss and not _q._basic_used)
	assert_false(_q.done)
	_q._on_wave_started(19, 0, null)
	_q._add(QuestData.Kind.BOSS_NO_BASIC, boss.is_boss and not _q._basic_used)
	assert_true(_q.done)


func test_every_quest_has_text_and_valid_rewards() -> void:
	for q in RunQuests.LIST.items:
		assert_ne(q.label(), q.text, "번역 있음 %s" % q.id)
		assert_true(RunQuests._valid_reward(_q._roll_reward(q, RUN.start_skills, RUN), RUN))


func test_dialog_returns_the_pick_and_esc_goes_back_or_skips() -> void:
	var dialog: QuestDialog = add_child_autofree(QuestDialog.new())
	var got: Array[String] = []
	dialog.chosen.connect(func(id: String) -> void: got.append(id))
	var offers: Array = [{"id": "slam", "reward": "rune:" + String(RUN.drop_runes[0].id)}]
	dialog.open(offers, RUN, true)
	(dialog._cards.get_child(0) as Button).pressed.emit()
	assert_false(dialog.visible)
	var esc: InputEventAction = InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	dialog.open(offers, RUN, true)
	dialog._input(esc)
	dialog.open(offers, RUN, false)
	assert_false(dialog._back.visible, "아레나 위에서는 돌아가기가 없다")
	dialog._input(esc)
	assert_eq(got, ["slam", QuestDialog.BACK, RunQuests.SKIP] as Array[String])


func test_going_back_from_menu_does_not_start_the_run() -> void:
	# 가짜 메뉴 장면: RunManager는 장면 경로로만 메뉴인지 본다.
	var tree: SceneTree = get_tree()
	var old_scene: Node = tree.current_scene
	var old_mode: int = RunManager.selected_mode
	var menu: Node = Node.new()
	menu.scene_file_path = RunManager.MENU_SCENE
	tree.root.add_child(menu)
	tree.current_scene = menu
	RunManager.selected_mode = RunManager.MODES.find(STAGE)
	RunManager.start_run()
	assert_true(RunManager._quest_dialog.visible)
	RunManager._quest_dialog._back.pressed.emit()
	assert_false(RunManager._changing_scene, "판을 시작하지 않는다")
	assert_false(tree.paused)
	assert_eq(SaveManager.data["quests"]["choice"], "", "다음에 다시 묻는다")
	RunManager.start_run()
	assert_true(RunManager._quest_dialog.visible, "다시 누르면 다시 열린다")
	RunManager._quest_dialog._back.pressed.emit()
	tree.current_scene = old_scene
	RunManager.selected_mode = old_mode
	menu.free()


func test_any_reaction_quest_counts_ground_reactions() -> void:
	_begin("any_reaction", "rune:" + String(RUN.drop_runes[0].id))
	Events.ground_reacted.emit()
	Events.reaction_seen.emit("REACTION_STEAM")
	assert_eq(_q.count, 2)
	_begin_only("melt")
	Events.ground_reacted.emit()
	assert_eq(_q.count, 0, "융해 의뢰는 융해만")


func _begin_only(id: String) -> void:
	SaveManager.data["quests"] = {"offers": [{"id": id, "reward": "rune:" + String(RUN.drop_runes[0].id)}], "choice": id, "count": 0}
	_q.begin(STAGE, RUN)


func test_swapping_skills_back_and_forth_never_shows_more_than_the_offer_count() -> void:
	for i in 10:
		SaveManager.data["quests"] = {"offers": [], "choice": "", "count": 0}
		_prepare()
		var first: Array = _q.offers().duplicate(true)
		_q.prepare(STAGE, _slots(["", ""]), RUN.start_skills, RUN, TABLE, 1)
		_prepare()
		assert_eq(_q.offers(), first, "처음 제안 3개 그대로")


func test_old_easy_offer_is_changed_to_currency() -> void:
	SaveManager.data["quests"] = {"offers": [{"id": "slam", "reward": "rune:fire"}, {"id": "clean_stage", "reward": "rune:fire"}], "choice": "", "count": 0}
	_prepare()
	assert_eq(_q.offers()[0]["reward"], "currency:%d" % RunQuests.LIST.currency_reward)
	assert_eq(_q.offers()[1]["reward"], "rune:fire", "어려운 의뢰는 그대로")


func test_count_carries_over_runs_until_done_or_canceled() -> void:
	_begin("dodge", "currency:100")
	for i in 4:
		Events.perfect_dodge.emit(Vector2.ZERO)
	_q.finish()
	SaveManager.data = SaveData.migrate(SaveManager.data.duplicate(true))
	_q.begin(STAGE, RUN)
	assert_eq(_q.count, 4, "껐다 켜도 이어진다")
	for i in 2:
		Events.perfect_dodge.emit(Vector2.ZERO)
	assert_true(_q.done, "두 판에 나눠 6번")
	assert_true(_q.finish()["done"])
	assert_eq(SaveManager.data["quests"]["count"], 0, "다음 의뢰는 0부터")
	_begin_only("dodge")
	Events.perfect_dodge.emit(Vector2.ZERO)
	_q.cancel()
	_q.choose("dodge")
	_q.begin(STAGE, RUN)
	assert_eq(_q.count, 0, "취소하면 횟수도 사라진다")


func test_chosen_quest_stays_when_skills_no_longer_fit() -> void:
	SaveManager.data["quests"] = {"offers": [{"id": "melt", "reward": "currency:100"}], "choice": "melt", "count": 5}
	assert_false(_q.prepare(STAGE, _slots(["", ""]), RUN.start_skills, RUN, TABLE, 1), "룬을 빼도 횟수를 지킨다")
	assert_eq(SaveManager.data["quests"]["count"], 5)


func test_skip_is_asked_again_from_menu() -> void:
	_prepare()
	_q.choose(RunQuests.SKIP)
	assert_false(_prepare(), "다시 하기는 건너뛴 그대로")
	_q.forget_skip()
	assert_true(_prepare())


func test_closing_the_window_mid_run_keeps_the_count() -> void:
	SaveManager.data["quests"] = {"offers": [{"id": "dodge", "reward": "currency:100"}], "choice": "dodge", "count": 0}
	RunManager.quests.begin(STAGE, RUN)
	RunManager.quests._add(QuestData.Kind.DODGE)
	RunManager._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	SaveManager.data = {}
	SaveManager.load_save()
	assert_eq(SaveManager.data["quests"]["count"], 1)
	RunManager.quests.cancel()
	RunManager.quests.finish()
