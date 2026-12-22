extends GutTest
# 스킬 조합·룬 합성은 확인 창의 "확인"을 눌러야 재화(룬)를 쓴다. 버튼만 눌렀거나 취소하면 그대로.

var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	SaveManager.save_path = "user://zz_test_fuse_confirm.json"
	SaveManager.data = SaveData.defaults()
	SaveManager.add_currency(1000000)


func after_each() -> void:
	DirAccess.remove_absolute("user://zz_test_fuse_confirm.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func test_skill_fusion_waits_for_confirm() -> void:
	var s: SkillScreen = (load("res://scenes/ui/skill_screen.tscn") as PackedScene).instantiate() as SkillScreen
	add_child_autofree(s)
	for skill in s.run.skill_pool:
		SaveManager.data["unlocked_skills"].append(String(skill.id))
	var recipe: FusionRecipe = null
	for r in s.run.fusions:
		if SkillUnlock.can_fuse(SaveManager.get_currency(), r, SaveManager.unlocked_skill_ids(), s.run.skill_unlock_step, s.run.skill_unlock_max_scale):
			recipe = r
			break
	assert_not_null(recipe, "조합할 수 있는 식이 있다")
	s.on_fuse_pressed(recipe)
	assert_true(s._confirm.visible, "확인 창")
	assert_eq(SaveManager.get_currency(), 1000000, "확인 전에는 그대로")
	s._confirm._cancel.pressed.emit()
	assert_eq(SaveManager.get_currency(), 1000000, "취소하면 그대로")
	s.on_fuse_pressed(recipe)
	s._confirm._ok.pressed.emit()
	assert_lt(SaveManager.get_currency(), 1000000, "확인하면 조합(성공·실패 모두 값을 낸다)")


func test_rune_fusion_waits_for_confirm() -> void:
	var s: RuneScreen = (load("res://scenes/ui/rune_screen.tscn") as PackedScene).instantiate() as RuneScreen
	add_child_autofree(s)
	var recipe: RuneRecipe = s.run.rune_fusions[0]
	SaveManager.add_stash("runes", recipe.a.id, recipe.count_a)
	SaveManager.add_stash("runes", recipe.b.id, recipe.count_b)
	s._on_fuse_pressed(recipe)
	assert_true(s._confirm.visible, "확인 창")
	assert_eq(SaveManager.get_currency(), 1000000, "확인 전에는 그대로")
	assert_eq(int(SaveManager.stash_runes().get(String(recipe.a.id), 0)), recipe.count_a, "룬도 그대로")
	s._confirm._ok.pressed.emit()
	assert_eq(SaveManager.get_currency(), 1000000 - recipe.cost, "확인하면 합성")
