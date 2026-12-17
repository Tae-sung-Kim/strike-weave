extends GutTest
# 장신구: 능력치 합산, 얻기(레벨 업·자동 장착), 드랍, 세이브 v20, 데이터 점검.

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


func test_data_is_complete() -> void:
	assert_eq(_run.accessories.size(), 15)
	var per_slot: Array = [0, 0, 0]
	var ids: Dictionary = {}
	for acc in _run.accessories:
		per_slot[acc.slot] += 1
		assert_false(ids.has(acc.id), "id 중복")
		ids[acc.id] = true
		assert_eq(acc.max_level(), 5, String(acc.id))
		assert_gt(acc.value_at(1), 0.0)
		for lv in range(2, acc.max_level() + 1):
			assert_gt(acc.value_at(lv), acc.value_at(lv - 1), "레벨이 오르면 값도 오른다: %s" % acc.id)
		assert_ne(tr(acc.display_name), acc.display_name, "번역 키 없음: %s" % acc.display_name)
	assert_eq(per_slot, [5, 5, 5])


func test_value_at_clamps() -> void:
	var a: AccessoryData = _acc("ring_power")
	assert_eq(a.value_at(0), 0.0)
	assert_eq(a.value_at(99), a.values[a.values.size() - 1])


func test_total_sums_only_equipped_of_that_stat() -> void:
	var owned: Dictionary = {"ring_quick": 2, "earring_quick": 1, "ring_power": 3}
	var worn: Dictionary = {"ring": "ring_quick", "earring": "earring_quick"}
	var want: float = _acc("ring_quick").value_at(2) + _acc("earring_quick").value_at(1)
	assert_almost_eq(AccessoryBonus.total(_run.accessories, owned, worn, AccessoryBonus.ATTACK_SPEED), want, 0.0001)
	assert_eq(AccessoryBonus.total(_run.accessories, owned, worn, AccessoryBonus.DAMAGE), 0.0, "안 낀 반지는 합산 안 됨")


func test_gain_levels_up_caps_and_auto_equips_empty_slot_only() -> void:
	var owned: Dictionary = {}
	var worn: Dictionary = {}
	var a: AccessoryData = _acc("ring_power")
	assert_eq(AccessoryBonus.gain(owned, worn, a), 1)
	assert_eq(worn["ring"], "ring_power")
	var b: AccessoryData = _acc("ring_life")
	AccessoryBonus.gain(owned, worn, b)
	assert_eq(worn["ring"], "ring_power", "이미 낀 부위는 안 바뀜")
	for i in 10:
		AccessoryBonus.gain(owned, worn, a)
	assert_eq(owned["ring_power"], a.max_level())


func test_loot_can_drop_accessory_only_when_ratio_set() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var none: Array[SkillData] = []
	var runes: Array[ElementData] = []
	var got: Resource = Loot.roll(1.0, none, {}, runes, 0.6, rng, _run.accessories, 1.0)
	assert_true(got is AccessoryData)
	assert_null(Loot.roll(1.0, none, {}, runes, 0.6, rng, _run.accessories, 0.0), "비율 0이면 장신구 없음(룬·스킬도 없으면 null)")


func test_save_manager_add_drops_stores_and_equips() -> void:
	var a: AccessoryData = _acc("bracelet_life")
	SaveManager.add_drops([a, a])
	assert_eq(SaveManager.get_accessory_levels()["bracelet_life"], 2)
	assert_eq(SaveManager.get_equipped_accessories()["bracelet"], "bracelet_life")
	var b: AccessoryData = _acc("bracelet_dodge")
	SaveManager.add_drops([b])
	assert_true(SaveManager.set_equipped_accessory(b))
	assert_eq(SaveManager.get_equipped_accessories()["bracelet"], "bracelet_dodge")
	assert_false(SaveManager.set_equipped_accessory(_acc("ring_life")), "안 가진 장신구는 못 낌")


func test_migrate_v19_adds_and_cleans_accessories() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 19
	old.erase("accessories")
	old.erase("equipped_accessories")
	var out: Dictionary = SaveData.migrate(old)
	assert_eq(out["accessories"], {})
	assert_eq(out["equipped_accessories"], {})
	var dirty: Dictionary = SaveData.defaults()
	dirty["accessories"] = {"ring_power": 2.0, "bad": 0, "x": "a"}
	dirty["equipped_accessories"] = {"ring": "ring_power", "earring": "not_owned", "bracelet": 5}
	var clean: Dictionary = SaveData.migrate(dirty)
	assert_eq(clean["accessories"], {"ring_power": 2})
	assert_eq(clean["equipped_accessories"], {"ring": "ring_power"})


func test_player_applies_equipped_accessories() -> void:
	var base: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(base)
	var base_damage: int = base.caster.damage
	var base_hp: int = base.health.max_hp
	SaveManager.data["accessories"] = {"ring_power": 5, "ring_life": 1, "earring_swift": 5}
	SaveManager.data["equipped_accessories"] = {"ring": "ring_power", "earring": "earring_swift"}
	var geared: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(geared)
	assert_gt(geared.caster.damage, base_damage, "대미지 +12%")
	assert_eq(geared.health.max_hp, base_hp, "체력 장신구는 안 꼈으니 그대로")
	assert_gt(geared._move_scale, base._move_scale, "이동 속도 +10%")
	SaveManager.data["equipped_accessories"] = {"ring": "ring_life"}
	var tough: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(tough)
	assert_gt(tough.health.max_hp, base_hp)


func test_describe_formats_stat_text() -> void:
	assert_eq(AccessoryBonus.describe(_acc("ring_power"), 3), "대미지 +7.0%")
	assert_eq(AccessoryBonus.describe(_acc("earring_focus"), 1), "콤보 시간 +0.2초")
	assert_eq(AccessoryBonus.describe(_acc("bracelet_dodge"), 5), "회피 쿨타임 -15.0%")


func test_looks_only_for_owned_equipped_items() -> void:
	var owned: Dictionary = {"earring_swift": 1, "ring_power": 1}
	assert_eq(AccessoryBonus.looks(_run.accessories, owned, {}).size(), 0)
	var worn: Dictionary = {"earring": "earring_swift", "ring": "ring_power", "bracelet": "bracelet_life"}
	assert_eq(AccessoryBonus.looks(_run.accessories, owned, worn).size(), 2, "안 가진 팔찌는 안 입힘")
	assert_eq(AccessoryBonus.looks(_run.accessories, owned, worn)[0].front_polygons.size(), 2, "귀걸이는 양쪽")


func test_look_screen_gear_tab_picks_and_applies() -> void:
	SaveManager.add_drops([_acc("earring_swift"), _acc("earring_quick")])
	var screen: LookScreen = (load("res://scenes/ui/look_screen.tscn") as PackedScene).instantiate() as LookScreen
	add_child_autofree(screen)
	screen.open()
	assert_eq(screen._gear._dropdowns[0].item_count, 3, "없음 + 보유 귀걸이 2개")
	assert_true(screen._apply_button.disabled)
	screen._gear._dropdowns[0].select(2)
	screen._gear._dropdowns[0].item_selected.emit(2)
	assert_false(screen._apply_button.disabled)
	assert_eq(SaveManager.get_equipped_accessories()["earring"], "earring_swift", "적용 전에는 그대로")
	screen._apply()
	assert_eq(SaveManager.get_equipped_accessories()["earring"], "earring_quick")
	screen._gear._dropdowns[0].item_selected.emit(0)
	screen._apply()
	assert_false(SaveManager.get_equipped_accessories().has("earring"), "없음을 고르면 해제")
