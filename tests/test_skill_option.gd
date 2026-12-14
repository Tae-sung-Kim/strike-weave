extends GutTest
# 스킬 옵션 칸: 영구 강화 단계가 열린 뒤에만 고른 옵션이 복사본에 적용되고, 선택은 세이브에 남는다.

const PATH: String = "user://zz_test_skill_option.json"
var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data.duplicate(true)
	SaveManager.save_path = PATH
	SaveManager.data = SaveData.defaults()


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func _skill() -> SkillData:
	var s: SkillData = SkillData.new()
	s.id = &"opt_test"
	s.area = 10.0
	var wide: SkillOption = SkillOption.new()
	wide.id = &"wide"
	wide.area_bonus = 0.5
	var far: SkillOption = SkillOption.new()
	far.id = &"far"
	far.pierce_bonus = 2
	s.options = [wide, far]
	return s


func test_option_applies_only_when_unlocked() -> void:
	var run: RunData = RunData.new()
	var s: SkillData = _skill()
	var locked: SkillData = SkillUpgrade.leveled(s, run.option_unlock_levels[0] - 1, run, [&"far"])
	assert_eq(locked.pierce_count, 0, "열리기 전엔 적용 안 됨")
	var open: SkillData = SkillUpgrade.leveled(s, run.option_unlock_levels[0], run, [&"far"])
	assert_eq(open.pierce_count, 2)
	assert_eq(s.pierce_count, 0, "원본은 그대로")


func test_no_option_or_unknown_id_changes_nothing() -> void:
	var run: RunData = RunData.new()
	var s: SkillData = _skill()
	assert_eq(SkillUpgrade.leveled(s, 8, run).pierce_count, 0)
	assert_eq(SkillUpgrade.leveled(s, 8, run, [&"nope"]).pierce_count, 0)


func test_set_and_get_skill_option() -> void:
	var s: SkillData = _skill()
	assert_eq(SaveManager.get_skill_option(s), &"")
	assert_true(SaveManager.set_skill_option(s, &"wide"))
	assert_eq(SaveManager.get_skill_option(s), &"wide")
	assert_false(SaveManager.set_skill_option(s, &"nope"), "없는 옵션")
	assert_eq(SaveManager.get_skill_option(s), &"wide", "실패하면 그대로")
	assert_true(SaveManager.set_skill_option(s, &""))
	assert_eq(SaveManager.get_skill_option(s), &"", "해제")


func test_migrate_v20_adds_and_sanitizes_skill_options() -> void:
	assert_eq(SaveData.migrate({"version": 20})["skill_options"], {})
	var out: Dictionary = SaveData.migrate({"version": 20, "skill_options": {"a": "x", "b": "", "c": 3}})
	assert_eq(out["skill_options"], {"a": "x"})


func test_row_locked_and_open() -> void:
	var run: RunData = RunData.new()
	var s: SkillData = _skill()
	var locked: Control = SkillOptionRow.build(s, run.option_unlock_levels[0] - 1, run, func() -> void: pass)
	assert_not_null(locked)
	assert_eq(locked.get_child_count(), 2, "옵션 칸 2개(4강·8강)")
	assert_eq(locked.get_child(0).get_child_count(), 2, "제목 + 잠금 글자")
	locked.free()
	var open: Control = SkillOptionRow.build(s, run.option_unlock_levels[0], run, func() -> void: pass)
	var pick: OptionButton = open.get_child(0).get_child(1) as OptionButton
	assert_eq(open.get_child(1).get_child_count(), 2, "8강 칸은 아직 잠김(제목 + 잠금 글자)")
	assert_eq(pick.item_count, 3, "없음 + 옵션 2개")
	pick.item_selected.emit(2)
	assert_eq(SaveManager.get_skill_option(s), &"far")
	open.free()
	assert_null(SkillOptionRow.build(SkillData.new(), 8, run, func() -> void: pass), "옵션이 없는 스킬")


func test_fused_skill_is_usable_only_with_fusion_weapons() -> void:
	var s: SkillData = SkillData.new()
	s.fused = true
	s.weapon_types = [WeaponData.WeaponType.DEFAULT]
	assert_false(s.usable_with(WeaponData.WeaponType.DEFAULT), "일반 검은 조합 스킬을 못 씀")
	assert_true(s.usable_with(WeaponData.WeaponType.BATTLE_MAGE), "마검은 검 계열 조합 스킬을 씀")
	assert_false(s.usable_with(WeaponData.WeaponType.SCEPTER), "계열이 다르면 못 씀")
	var plain: SkillData = SkillData.new()
	plain.weapon_types = [WeaponData.WeaponType.DEFAULT]
	assert_true(plain.usable_with(WeaponData.WeaponType.DEFAULT), "조합 스킬이 아니면 그대로")
	var common: SkillData = SkillData.new()
	common.fused = true
	assert_false(common.usable_with(WeaponData.WeaponType.STAFF), "공통 조합 스킬도 일반 무기는 못 씀")
	assert_true(common.usable_with(WeaponData.WeaponType.SNIPER))


func test_two_option_slots_apply_separately() -> void:
	var run: RunData = RunData.new()
	var s: SkillData = _skill()
	assert_eq(run.option_unlock_levels.size(), 2)
	var one: SkillData = SkillUpgrade.leveled(s, run.option_unlock_levels[0], run, [&"far", &"wide"])
	var both: SkillData = SkillUpgrade.leveled(s, run.option_unlock_levels[1], run, [&"far", &"wide"])
	var same: SkillData = SkillUpgrade.leveled(s, run.option_unlock_levels[1], run, [&"far", &"far"])
	assert_gt(both.area, one.area, "둘째 칸은 8강부터 적용")
	assert_eq(same.pierce_count, SkillUpgrade.leveled(s, run.option_unlock_levels[1], run, [&"far"]).pierce_count, "같은 옵션은 한 번만")
	assert_true(SaveManager.set_skill_option(s, &"wide", 1))
	assert_eq(SaveManager.get_skill_option(s, 1), &"wide")
	assert_eq(SaveManager.get_skill_option(s, 0), &"", "첫 칸은 그대로")
