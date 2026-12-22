extends GutTest
# 외형 창: 부위마다 선택지가 있고, 고르는 동안은 저장되지 않으며(적용 버튼으로 저장, 닫기는 버림) 같은 부위 안에서 하나만 눌려 있다.


func _screen() -> LookScreen:
	var screen: LookScreen = (load("res://scenes/ui/look_screen.tscn") as PackedScene).instantiate() as LookScreen
	add_child_autofree(screen)
	return screen


var _orig_path: String
var _orig_data: Dictionary


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	SaveManager.data = SaveData.defaults()
	SaveManager.save_path = "user://test_look_screen.json"


func after_each() -> void:
	DirAccess.remove_absolute("user://test_look_screen.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func test_has_choices_for_each_slot() -> void:
	var s: LookScreen = _screen()
	for slot in 3:
		assert_eq(s._picker.choices[slot].size(), LookSelect.of_slot(s.run.looks, slot as LookData.Slot).size())
		assert_gt(s._picker.choices[slot].size(), 1)


func test_choosing_marks_only_one_per_slot_and_saves_only_on_apply() -> void:
	SaveManager.add_currency(1000)  # 긴 머리는 판매 외형
	var s: LookScreen = _screen()
	s.open()
	var hair: Array = s._picker.choices[1]
	(hair[2] as Button).button_pressed = true
	(hair[2] as Button).pressed.emit()
	assert_true((hair[2] as Button).button_pressed)
	assert_false((hair[0] as Button).button_pressed)
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.HAIR), "", "적용 전에는 저장 안 됨")
	assert_true(s._apply_button.disabled, "안 산 외형이 있으면 적용 못 함")
	assert_true(s._buy_button.visible, "구매 버튼이 보인다")
	s._buy_button.pressed.emit()
	assert_true(s._buy_dialog.visible, "구매 확인 창")
	assert_eq(s._buy_dialog._list.get_child_count(), 1, "살 목록: 긴 머리 하나")
	assert_eq(SaveManager.get_currency(), 1000, "확인 전에는 값을 안 냄")
	s._buy_dialog._buy.pressed.emit()
	assert_eq(SaveManager.get_currency(), 1000 - (load("res://data/looks/long_hair.tres") as LookData).price, "구매하면 값을 낸다")
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.HAIR), "", "구매만으로는 적용 안 됨")
	assert_false(s._apply_button.disabled, "산 뒤에는 적용 가능")
	s._apply_button.pressed.emit()
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.HAIR), "long_hair")
	assert_true(s._apply_button.disabled, "적용하면 다시 꺼짐")
	s.close()


func test_close_discards_unapplied_choice() -> void:
	var s: LookScreen = _screen()
	s.open()
	(s._picker.choices[0][1] as Button).pressed.emit()
	s.close()
	s.open()
	assert_true(s._apply_button.disabled)
	assert_true((s._picker.choices[0][0] as Button).button_pressed, "버렸으니 저장된 값(남성)")
	assert_eq(SaveManager.get_selected_look_id(LookData.Slot.GENDER), "")


func test_open_marks_saved_choice() -> void:
	SaveManager.data["selected_look"]["gender"] = "female"
	var s: LookScreen = _screen()
	s.open()
	assert_true((s._picker.choices[0][1] as Button).button_pressed)
	assert_false((s._picker.choices[0][0] as Button).button_pressed)


func test_preview_cycles_levels_and_applies_to_stage() -> void:
	var s: LookScreen = _screen()
	s.open()
	s._shift_preview(1)
	s._shift_preview(1)
	assert_eq(s.stage.preview_level, LevelTiers.STEPS[s._preview_step - 1])
	var before: int = s._preview_step
	s._shift_preview(-1)
	assert_eq(s._preview_step, before - 1)
	for i in LevelTiers.STEPS.size() + 1:
		s._shift_preview(1)
	assert_eq(s._preview_step, before - 1, "한 바퀴 돌면 제자리")


func test_gender_hides_other_gender_accessories_and_resets() -> void:
	var s: LookScreen = _screen()
	s.open()
	s._on_chosen(load("res://data/looks/female.tres"))
	s._on_chosen(load("res://data/looks/ribbon.tres"))
	s._on_chosen(load("res://data/looks/male.tres"))
	assert_eq(s._pending["accessory"], "", "남성으로 바꾸면 여성 전용 리본은 기본으로")
	for b: Button in s._picker.choices[LookData.Slot.ACCESSORY]:
		var look: LookData = b.get_meta("look")
		assert_eq(b.visible, look.gender != &"female", "%s: 남성은 여성 전용을 안 본다" % look.id)
	s.close()


func test_buy_dialog_unchecked_look_is_dropped() -> void:
	SaveManager.add_currency(5000)
	var s: LookScreen = _screen()
	s.open()
	s._on_chosen(load("res://data/looks/long_hair.tres"))
	s._on_chosen(load("res://data/looks/glasses.tres"))
	s._ask_buy()
	assert_eq(s._buy_dialog._checks.size(), 2, "살 목록 2개")
	s._buy_dialog._checks[1].button_pressed = false
	s._buy_dialog._buy.pressed.emit()
	assert_eq(SaveManager.get_currency(), 5000 - (load("res://data/looks/long_hair.tres") as LookData).price, "체크한 것만 산다")
	assert_eq(s._pending["accessory"], "", "뺀 안경은 저장된 값으로 되돌림")
	assert_false(s._buy_button.visible, "더 살 것 없음")
	s.close()


func test_fuse_opens_result_dialog() -> void:
	var s: LookScreen = _screen()
	s.open()
	s._gear.fused.emit({"uid": 1, "id": s.run.accessories[0].id, "roll": 0.5, "opts": []})
	assert_true(s._fuse_dialog.visible, "조합 결과 창")
	s.close()


func test_fuse_asks_first_and_warns_about_trophy() -> void:
	SaveManager.add_currency(1000)
	var s: LookScreen = _screen()
	var trophy: AccessoryData = null
	for d in s.run.accessories:
		if d.boss_trophy and d.slot == 0:
			trophy = d
	var normal: AccessoryData = AccessoryItems.fuse_pool(s.run.accessories, 0, false)[0]
	var uids: Array = [SaveManager.acc.gain(trophy)["uid"], SaveManager.acc.gain(normal)["uid"], SaveManager.acc.gain(normal)["uid"]]
	SaveManager.acc.unequip("earring")  # 첫 낱개는 빈 칸에 자동 장착될 수 있다
	s.open()
	s._gear.storage._picked = uids
	s._gear.storage._fuse_button.pressed.emit()
	assert_true(s._confirm.visible, "조합 전에 확인 창")
	assert_eq(SaveManager.get_accessory_items().size(), 3, "확인 전에는 재료가 그대로")
	var text: String = ""
	for c in s._confirm._lines.get_children():
		if c is Label:
			text += (c as Label).text + "\n"
	assert_string_contains(text, tr("ACC_FUSE_WARN_TROPHY") % 1, "전리품 경고")
	assert_string_contains(text, tr("ACC_FUSE_WARN_MIXED"), "섞임 경고")
	s._confirm._cancel.pressed.emit()
	assert_eq(SaveManager.get_accessory_items().size(), 3, "취소하면 그대로")
	s._gear.storage._fuse_button.pressed.emit()
	s._confirm._ok.pressed.emit()
	assert_eq(SaveManager.get_accessory_items().size(), 1, "확인하면 조합")
	s.close()
