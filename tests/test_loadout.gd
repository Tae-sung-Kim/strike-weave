extends GutTest
# 웨이브 사이 정비(Loadout.equip).

var slash: SkillData
var spin: SkillData
var fire: ElementData
var water: ElementData
var slots: Array[SkillData]
var bag: Array[Resource]


func before_each() -> void:
	slash = load("res://data/skills/slash.tres")
	spin = load("res://data/skills/spin_slash.tres")
	fire = load("res://data/elements/fire.tres")
	water = load("res://data/elements/water.tres")
	slots = [slash.duplicate(), null]
	bag = []


func test_rune_sets_element_and_leaves_original() -> void:
	bag = [fire]
	assert_true(Loadout.equip(slots, bag, 0, 0))
	assert_eq(slots[0].element, fire)
	assert_true(bag.is_empty(), "룬은 가방에서 빠짐")
	assert_null(slash.element, "원본 .tres는 그대로")


func test_replaced_rune_returns_to_bag() -> void:
	bag = [fire, water]
	Loadout.equip(slots, bag, 0, 0)
	assert_true(Loadout.equip(slots, bag, 0, 0), "물 룬으로 바꿈")
	assert_eq(slots[0].element, water)
	assert_eq(bag, [fire] as Array[Resource], "불 룬은 가방으로 돌아옴")


func test_rune_on_empty_slot_rejected() -> void:
	bag = [fire]
	assert_false(Loadout.equip(slots, bag, 0, 1))
	assert_eq(bag.size(), 1, "가방 그대로")


func test_skill_swap_keeps_old_with_rune_and_upgrades() -> void:
	slots[0] = slash.with_element(fire)
	slots[0].damage_multiplier = 9.0
	var old: SkillData = slots[0]
	bag = [spin]
	assert_true(Loadout.equip(slots, bag, 0, 0))
	assert_eq(slots[0].id, spin.id)
	assert_ne(slots[0], spin, "칸에는 복사본")
	assert_eq(bag, [old] as Array[Resource], "옛 스킬이 룬·강화 그대로 가방으로")
	assert_eq((bag[0] as SkillData).element, fire)
	assert_eq((bag[0] as SkillData).damage_multiplier, 9.0)


func test_skill_into_empty_slot() -> void:
	bag = [spin]
	assert_true(Loadout.equip(slots, bag, 0, 1))
	assert_eq(slots[1].id, spin.id)
	assert_true(bag.is_empty())


func test_bad_index_rejected() -> void:
	bag = [fire]
	assert_false(Loadout.equip(slots, bag, 3, 0))
	assert_false(Loadout.equip(slots, bag, 0, 9))
