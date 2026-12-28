extends GutTest
# 장착 화면 콤보 미리보기: 고른 칸 기준으로 다른 칸의 배율·반응을 보여 주고, 강화 옵션이 거는 상태도 반영한다.

var _orig_path: String
var _orig_data: Dictionary
var _screen: EquipScreen


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data.duplicate(true)
	SaveManager.save_path = "user://zz_test_equip_combo.dat"
	SaveManager.data = SaveData.defaults()
	SaveManager.data["unlocked_skills"] = ["slash", "thrust"]
	_screen = load("res://scenes/ui/equip_screen.tscn").instantiate()
	add_child_autofree(_screen)


func after_each() -> void:
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func _open(slots: Array) -> void:
	SaveManager.data["loadouts"][SaveManager._loadout_key()] = slots
	_screen.open()


func _texts() -> String:
	return " | ".join(_screen._combo_line.get_children().map(func(l: Label) -> String: return l.text))


func test_line_follows_the_selected_slot() -> void:
	_open([{"skill": "slash", "rune": ""}, {"skill": "thrust", "rune": ""}])
	assert_string_contains(_texts(), "W ×1.5")
	_screen.on_slot_pressed(1)
	assert_string_contains(_texts(), "Q ×0.84", "찌르기 → 베기 ×0.7, 찌르기가 건 출혈 → 베기 ×1.2")
	_screen.on_slot_pressed(2)
	assert_eq(_texts(), tr("EQUIP_COMBO_NONE"), "빈 칸")


func test_line_counts_upgrade_option_status() -> void:
	var slots: Array = [{"skill": "slash", "rune": ""}, {"skill": "thrust", "rune": "ice"}]
	_open(slots)
	assert_false(tr("REACTION_STEAM") in _texts())
	SaveManager.data["skill_levels"]["slash"] = 10
	SaveManager.data["skill_options"]["slash"] = "ignite"
	_open(slots)
	assert_true(tr("REACTION_STEAM") in _texts(), "점화 옵션(화상) → 얼음 룬(물 + 바람): 증기 폭발. 실제: " + _texts())
