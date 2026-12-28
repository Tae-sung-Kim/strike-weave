extends GutTest
# 처음 사는 무기도 시작 스킬만으로 순서 콤보를 낼 수 있다.

const RUN: RunData = preload("res://data/waves/run_default.tres")
const TABLE: ComboTable = preload("res://data/skills/combo_table.tres")

var _saved_path: String


func before_each() -> void:
	_saved_path = SaveManager.save_path
	SaveManager.save_path = "user://test_start_skills.json"
	SaveManager.data = SaveData.defaults()


func after_each() -> void:
	SaveManager.save_path = _saved_path


func _skill(id: String) -> SkillData:
	return load("res://data/skills/%s.tres" % id)


func _order(from: String, to: String) -> float:
	return SkillCombo.sequence_multiplier(_skill(from).combo_tags(), _skill(to).combo_tags(), 0.5, TABLE)


func test_shop_weapons_start_with_three_free_skills_that_combo() -> void:
	for id in ["default", "bow", "staff"]:
		var weapon: WeaponData = load("res://data/weapons/%s.tres" % id)
		var skills: Array[SkillData] = RunLoadout.start_slots(RUN, weapon, 5).filter(func(s: SkillData) -> bool: return s != null)
		assert_eq(skills.size(), 3, id)
		var best: float = 1.0
		for a in skills:
			# 돈을 내야 하면 장착 화면에 안 나와서, 다른 스킬을 끼우는 순간 사라진다.
			assert_true(SkillUnlock.is_unlocked(a, []), "%s %s 무료" % [id, a.id])
			for b in skills:
				if a != b:
					best = maxf(best, SkillCombo.sequence_multiplier(a.combo_tags(), b.combo_tags(), 0.5, TABLE))
		assert_gt(best, 1.0, "%s 시작 스킬끼리 되는 순서" % id)
		var shown: Array = RunLoadout.saved_or_start(RUN, weapon, 5).filter(func(e: Dictionary) -> bool: return e["skill"] != "")
		assert_eq(shown.size(), 3, "%s 장착 화면에도 그대로" % id)


func test_magic_into_area_does_not_stack_with_shot_or_dash() -> void:
	assert_almost_eq(_order("magic_bolt", "mana_pulse"), 1.3, 0.001)
	assert_almost_eq(_order("throwing_dagger", "burst_arrow"), 1.3, 0.001)
	assert_almost_eq(_order("arcane_snipe", "arcane_arrow_rain"), 1.3, 0.001, "사격 + 마법이어도 한 번만")
	var dash_magic: Array[StringName] = [&"dash", &"magic"]
	assert_almost_eq(SkillCombo.sequence_multiplier(dash_magic, _skill("mana_pulse").combo_tags(), 0.5, TABLE), 1.3, 0.001)
