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


func test_offers_stay_until_progress_then_change() -> void:
	assert_true(_prepare())
	var first: Array = _q.offers().duplicate(true)
	assert_eq(first.size(), 3)
	assert_true(_prepare(), "아직 안 골랐으면 다시 묻는다")
	assert_eq(_q.offers(), first, "껐다 켜도 같은 의뢰")
	_q.choose(first[0]["id"])
	_q.begin(STAGE, RUN)
	assert_false(_q.finish(false).is_empty())
	assert_false(_prepare(), "한 단계도 못 깼으면 고른 의뢰 그대로")
	_q.begin(STAGE, RUN)
	_q.finish(true)
	assert_true(_prepare(), "단계를 깬 판이 끝나면 새 의뢰")


func test_not_offered_in_boss_rush_or_before_first_clear() -> void:
	assert_false(_q.prepare(RUSH, _slots(["ice", "fire"]), RUN.start_skills, RUN, TABLE, 1))
	SaveManager.data["weapon_stages"] = {}
	assert_false(_prepare())


func _begin(id: String, reward: String) -> void:
	SaveManager.data["quests"] = {"offers": [{"id": id, "reward": reward}], "choice": id}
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
	var result: Dictionary = _q.finish(false)
	assert_true(result["done"])
	assert_eq(SaveManager.stash_count("runes", rune.id), 1)
	assert_true(_q.finish(false).is_empty())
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
	assert_true(_q.finish(true)["done"], "결과 화면에는 완료로 보인다")
	assert_eq(SaveManager.stash_count("runes", rune.id), 1)


func test_failed_quest_pays_nothing() -> void:
	_begin("slam", "rune:" + String(RUN.drop_runes[0].id))
	Events.enemy_slammed.emit()
	assert_false(_q.finish(true)["done"])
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
		assert_not_null(RunQuests.find_reward(_q._roll_reward(q, RUN.start_skills, RUN), RUN))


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
	SaveManager.data["quests"] = {"offers": [{"id": id, "reward": "rune:" + String(RUN.drop_runes[0].id)}], "choice": id}
	_q.begin(STAGE, RUN)


func test_swapping_skills_back_and_forth_never_shows_more_than_the_offer_count() -> void:
	for i in 10:
		SaveManager.data["quests"] = {"offers": [], "choice": ""}
		_prepare()
		var first: Array = _q.offers().duplicate(true)
		_q.prepare(STAGE, _slots(["", ""]), RUN.start_skills, RUN, TABLE, 1)
		_prepare()
		assert_eq(_q.offers(), first, "처음 제안 3개 그대로")
