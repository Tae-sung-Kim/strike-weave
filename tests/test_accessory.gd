extends GutTest
# 장신구 낱개: 랜덤 수치·옵션, 합산, 얻기(자동 장착·보관 한도), 판매, 같은 부위 조합, 세이브 변환(v27), 화면.

var _run: RunData = load("res://data/waves/run_default.tres")
var _orig_path: String
var _orig_data: Dictionary
var _orig_locale: String


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	_orig_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")  # 글자 비교 테스트는 사용자가 고른 언어와 상관없이 한국어로
	SaveManager.data = SaveData.defaults()
	SaveManager.save_path = "user://test_accessory.json"


func after_each() -> void:
	DirAccess.remove_absolute("user://test_accessory.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data
	TranslationServer.set_locale(_orig_locale)


func _acc(id: String) -> AccessoryData:
	return AccessoryBonus.find(_run.accessories, id)


func _item(uid: int, id: String, roll: float, opts: Array = []) -> Dictionary:
	return {"uid": uid, "id": id, "roll": roll, "opts": opts}


func test_data_is_complete() -> void:
	assert_eq(_run.accessories.size(), 15)
	var per_slot: Array = [0, 0, 0]
	var ids: Dictionary = {}
	for acc in _run.accessories:
		per_slot[acc.slot] += 1
		assert_false(ids.has(acc.id), "id 중복")
		ids[acc.id] = true
		assert_gt(acc.value_min, 0.0)
		assert_gt(acc.value_max, acc.value_min, String(acc.id))
		assert_ne(tr(acc.display_name), acc.display_name, "번역 키 없음: %s" % acc.display_name)
	assert_eq(per_slot, [5, 5, 5])
	for a in AccessoryBonus.RULES.affixes:
		assert_gt(a.value_max, a.value_min)
		assert_false(AccessoryBonus.stat_text(a.stat, a.value_max, a.element).begins_with("ACC_STAT"), "번역 키 있음")


func test_roll_stays_in_range_and_option_counts() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var rules: AccessoryRules = AccessoryBonus.RULES
	for i in 50:
		var normal: Dictionary = AccessoryItems.roll(_acc("ring_power"), rules, rng, false)
		assert_between(normal["opts"].size(), rules.drop_options_min, rules.drop_options_max)
		assert_between(normal["roll"], 0.0, 1.0)
		var rare: Dictionary = AccessoryItems.roll(_acc("ring_power"), rules, rng, true)
		assert_between(rare["opts"].size(), 1, 2, "조합·전리품은 옵션 1~2개")
		var trophy: Dictionary = AccessoryItems.roll(_acc("trophy_ring_ward"), rules, rng, true)
		assert_true(trophy["roll"] >= rules.trophy_roll_floor, "전리품은 수치 하한이 높다")
		var seen: Dictionary = {}
		for o in rare["opts"]:
			var key: String = o["stat"] + o["element"]
			assert_false(seen.has(key), "같은 옵션 두 번 안 붙음")
			seen[key] = true


func test_same_accessory_values_differ_by_roll() -> void:
	var a: AccessoryData = _acc("ring_power")
	assert_lt(a.value_of(0.1), a.value_of(0.9))
	assert_eq(a.value_of(0.0), a.value_min)
	assert_eq(a.value_of(1.0), a.value_max)


func test_total_sums_base_and_options_of_equipped_only() -> void:
	var opt: Dictionary = {"stat": "damage", "element": "", "roll": 1.0}
	var items: Array = [_item(1, "ring_power", 0.0, [opt]), _item(2, "ring_quick", 1.0), _item(3, "earring_swift", 1.0)]
	var worn: Dictionary = {"ring": 1, "earring": 3}
	var dmg_affix: AccessoryAffix = AccessoryItems.find_affix(AccessoryBonus.RULES, &"damage", &"")
	assert_almost_eq(AccessoryBonus.total(_run.accessories, items, worn, AccessoryBonus.DAMAGE), _acc("ring_power").value_min + dmg_affix.value_max, 0.0001)
	assert_eq(AccessoryBonus.total(_run.accessories, items, worn, AccessoryBonus.ATTACK_SPEED), 0.0, "안 낀 반지는 안 센다")


func test_total_texts_merge_same_stat() -> void:
	var move_opt: Dictionary = {"stat": "move", "element": "", "roll": 0.0}
	var fire: Dictionary = {"stat": "element_damage", "element": "fire", "roll": 0.0}
	var ice: Dictionary = {"stat": "element_damage", "element": "ice", "roll": 0.0}
	var items: Array = [_item(1, "earring_swift", 0.0, [move_opt]), _item(2, "bracelet_swift", 0.0, [fire, ice])]
	var worn: Dictionary = {"earring": 1, "bracelet": 2}
	var texts: PackedStringArray = AccessoryBonus.total_texts(_run.accessories, items, worn)
	var move_total: float = AccessoryBonus.total(_run.accessories, items, worn, &"move")
	assert_eq(texts[0], AccessoryBonus.stat_text(&"move", move_total), "이동 속도 셋은 더해서 한 줄")
	assert_eq(texts.size(), 3, "이동 속도 1 + 불 1 + 얼음 1(속성은 따로)")


func test_element_bonus_from_options() -> void:
	var items: Array = [_item(1, "ring_power", 0.5, [{"stat": "element_damage", "element": "fire", "roll": 0.0}])]
	var bonus: Dictionary = AccessoryBonus.element_bonus(items, {"ring": 1})
	var fire_affix: AccessoryAffix = AccessoryItems.find_affix(AccessoryBonus.RULES, &"element_damage", &"fire")
	assert_almost_eq(float(bonus[&"fire"]), fire_affix.value_min, 0.0001)
	assert_true(AccessoryBonus.item_text(_acc("ring_power"), items[0]).contains("불"))


func test_gain_auto_equips_empty_slot_and_caps_storage() -> void:
	SaveManager.add_drops([_acc("bracelet_life"), _acc("bracelet_life")])
	var items: Array = SaveManager.get_accessory_items()
	assert_eq(items.size(), 2, "같은 장신구도 낱개 2개")
	assert_ne(items[0]["uid"], items[1]["uid"])
	assert_eq(SaveManager.get_equipped_accessories()["bracelet"], items[0]["uid"], "비어 있던 부위만 자동 장착")
	for i in AccessoryBonus.RULES.max_items:
		SaveManager.acc.gain(_acc("ring_power"))
	assert_eq(SaveManager.get_accessory_items().size(), AccessoryBonus.RULES.max_items)
	var before: int = SaveManager.get_currency()
	assert_true(SaveManager.acc.gain(_acc("ring_power")).is_empty(), "꽉 차면 넣지 않고")
	assert_eq(SaveManager.get_currency(), before + AccessoryBonus.RULES.sell_price, "바로 판다")


func test_sell_gives_currency_but_not_equipped() -> void:
	SaveManager.data["accessories"] = [_item(1, "ring_power", 0.5), _item(2, "trophy_ring_ward", 0.5)]
	SaveManager.data["equipped_accessories"] = {"ring": 1}
	assert_eq(SaveManager.acc.sell(1, _run.accessories), 0, "장착 중은 못 판다")
	assert_eq(SaveManager.acc.sell(2, _run.accessories), AccessoryBonus.RULES.trophy_sell_price)
	assert_eq(SaveManager.get_accessory_items().size(), 1)


func test_fuse_three_same_slot_makes_same_slot_with_options() -> void:
	SaveManager.add_currency(1000)
	SaveManager.data["accessories"] = [_item(1, "ring_power", 0.1), _item(2, "ring_quick", 0.1), _item(3, "ring_life", 0.1), _item(4, "earring_swift", 0.1), _item(5, "ring_focus", 0.1)]
	SaveManager.data["equipped_accessories"] = {"ring": 5}
	assert_false(SaveManager.acc.can_fuse([1, 2], _run.accessories), "3개가 필요")
	assert_false(SaveManager.acc.can_fuse([1, 2, 4], _run.accessories), "다른 부위는 안 됨")
	assert_false(SaveManager.acc.can_fuse([1, 2, 5], _run.accessories), "장착 중은 안 됨")
	var made: Dictionary = SaveManager.acc.fuse([1, 2, 3], _run.accessories)
	assert_false(made.is_empty())
	var def: AccessoryData = _acc(made["id"])
	assert_eq(def.slot, AccessoryData.Slot.RING, "반지는 반지로")
	assert_false(def.boss_trophy, "일반 재료면 일반 장신구")
	assert_between(made["opts"].size(), 1, 2)
	assert_eq(SaveManager.get_accessory_items().size(), 3, "3개 쓰고 1개 생김")
	assert_eq(SaveManager.get_currency(), 1000 - AccessoryBonus.RULES.fuse_cost)


func test_fuse_three_trophies_gives_trophy() -> void:
	SaveManager.add_currency(1000)
	SaveManager.data["accessories"] = [_item(1, "trophy_ring_ward", 0.5), _item(2, "trophy_ring_ward", 0.5), _item(3, "trophy_ring_ward", 0.5)]
	var made: Dictionary = SaveManager.acc.fuse([1, 2, 3], _run.accessories)
	assert_true(_acc(made["id"]).boss_trophy)
	assert_true(made["roll"] >= AccessoryBonus.RULES.trophy_roll_floor)


func test_migrate_old_levels_to_items() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 26
	old["accessories"] = {"ring_power": 5, "earring_swift": 1, "bad": 0, "x": "a"}
	old["equipped_accessories"] = {"ring": "ring_power", "earring": "not_owned", "bracelet": 5}
	var out: Dictionary = SaveData.migrate(old)
	assert_eq(out["accessories"].size(), 2)
	var ring: Dictionary = {}
	for it in out["accessories"]:
		if it["id"] == "ring_power":
			ring = it
	assert_eq(ring["roll"], 1.0, "레벨 5 = 범위 최대")
	assert_eq(out["equipped_accessories"], {"ring": ring["uid"]})
	var again: Dictionary = SaveData.migrate(out)
	assert_eq(again["accessories"], out["accessories"], "새 형식은 그대로")
	assert_eq(again["equipped_accessories"], out["equipped_accessories"])


func test_player_applies_equipped_accessories() -> void:
	var base: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(base)
	var base_damage: int = base.caster.damage
	var base_hp: int = base.health.max_hp
	SaveManager.data["accessories"] = [_item(1, "ring_power", 1.0, [{"stat": "element_damage", "element": "fire", "roll": 1.0}]), _item(2, "ring_life", 1.0), _item(3, "earring_swift", 1.0)]
	SaveManager.data["equipped_accessories"] = {"ring": 1, "earring": 3}
	var geared: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(geared)
	assert_gt(geared.caster.damage, base_damage)
	assert_eq(geared.health.max_hp, base_hp, "체력 장신구는 안 꼈으니 그대로")
	assert_gt(geared._move_scale, base._move_scale)
	assert_gt(float(geared.caster.bonus_element.get(&"fire", 0.0)), 0.0)
	SaveManager.data["equipped_accessories"] = {"ring": 2}
	var tough: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(tough)
	assert_gt(tough.health.max_hp, base_hp)


func test_describe_formats_stat_text() -> void:
	assert_eq(AccessoryBonus.describe(_acc("ring_power"), _item(1, "ring_power", 1.0)), "대미지 +12.0%")
	assert_eq(AccessoryBonus.stat_text(AccessoryBonus.CHAIN_TIME, 0.2), "콤보 시간 +0.2초")
	assert_eq(AccessoryBonus.stat_text(AccessoryBonus.ELEMENT_DAMAGE, 0.05, &"fire"), "불 스킬 대미지 +5.0%")


func test_looks_only_for_owned_equipped_items() -> void:
	var items: Array = [_item(1, "earring_swift", 0.5), _item(2, "ring_power", 0.5)]
	assert_eq(AccessoryBonus.looks(_run.accessories, items, {}).size(), 0)
	var worn: Dictionary = {"earring": 1, "ring": 2, "bracelet": 99}
	assert_eq(AccessoryBonus.looks(_run.accessories, items, worn).size(), 2, "없는 낱개는 안 입힘")
	assert_eq(AccessoryBonus.looks(_run.accessories, items, worn)[0].front_polygons.size(), 2, "귀걸이는 양쪽")


func test_look_screen_gear_tab_picks_applies_and_sells() -> void:
	SaveManager.add_drops([_acc("earring_swift"), _acc("earring_quick")])
	var first: int = SaveManager.get_equipped_accessories()["earring"]
	var screen: LookScreen = (load("res://scenes/ui/look_screen.tscn") as PackedScene).instantiate() as LookScreen
	add_child_autofree(screen)
	screen.open()
	assert_eq(screen._gear._dropdowns[0].item_count, 3, "없음 + 귀걸이 낱개 2개")
	assert_true(screen._apply_button.disabled)
	var other_index: int = 1 if screen._gear._uids[0][0] != first else 2
	screen._gear._dropdowns[0].select(other_index)
	screen._gear._dropdowns[0].item_selected.emit(other_index)
	assert_false(screen._apply_button.disabled)
	assert_eq(SaveManager.get_equipped_accessories()["earring"], first, "적용 전에는 그대로")
	screen._apply()
	assert_ne(SaveManager.get_equipped_accessories()["earring"], first)
	screen._gear.storage._on_sell(first)
	assert_eq(SaveManager.get_accessory_items().size(), 1, "장착 안 한 것은 팔린다")
	screen._gear._dropdowns[0].item_selected.emit(0)
	screen._apply()
	assert_false(SaveManager.get_equipped_accessories().has("earring"), "없음을 고르면 해제")


func test_fuse_floor_follows_material_rolls() -> void:
	SaveManager.data["currency"] = 100000
	for roll: float in [0.0, 1.0]:
		var lowest: float = 1.0
		for i in 100:
			SaveManager.data["accessories"] = []
			for uid in [1, 2, 3]:
				SaveManager.data["accessories"].append({"uid": uid, "id": "ring_power", "roll": roll, "opts": []})
			lowest = minf(lowest, SaveManager.acc.fuse([1, 2, 3], _run.accessories)["roll"])
		if roll == 0.0:
			assert_lt(lowest, 0.3, "나쁜 재료는 최소값부터")
		else:
			assert_between(lowest, 0.5, 0.7, "가장 좋은 재료 3개면 절반부터")
