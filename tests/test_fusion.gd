extends GutTest
# Fusion.find / Loadout.fuse: 스킬 조합.

var a: SkillData
var b: SkillData
var c: SkillData
var out: SkillData
var recipes: Array[FusionRecipe] = []


func _skill(id: StringName) -> SkillData:
	var s: SkillData = SkillData.new()
	s.id = id
	return s


func before_each() -> void:
	a = _skill(&"a")
	b = _skill(&"b")
	c = _skill(&"c")
	out = _skill(&"ab")
	var r: FusionRecipe = FusionRecipe.new()
	r.a = a
	r.b = b
	r.result = out
	recipes = [r]


func test_find_any_order_by_id() -> void:
	assert_eq(Fusion.find(a, b, recipes), out)
	assert_eq(Fusion.find(b.duplicate(), a.duplicate(), recipes), out, "복사본·순서 무관")
	assert_null(Fusion.find(a, c, recipes))
	assert_null(Fusion.find(a, null, recipes))


func test_any_possible_ignores_empty_slots() -> void:
	assert_true(Fusion.any_possible([a, null, b] as Array[SkillData], recipes))
	assert_false(Fusion.any_possible([a, null, c] as Array[SkillData], recipes))


func test_fuse_slot_and_bag_returns_rune() -> void:
	var fire: ElementData = ElementData.new()
	var slots: Array[SkillData] = [a.with_element(fire), null]
	var bag: Array[Resource] = [c, b]
	var result: SkillData = Loadout.fuse(slots, bag, Vector2i(Loadout.SLOT, 0), Vector2i(Loadout.BAG, 1), recipes)
	assert_eq(result, out)
	assert_null(slots[0], "칸 비움")
	assert_eq(bag.size(), 3, "c + 룬 + 결과")
	assert_eq(bag[0], c)
	assert_true(bag.has(fire), "룬은 가방으로")
	assert_eq((bag[-1] as SkillData).id, &"ab", "결과는 가방 끝(복사본)")


func test_fuse_two_bag_items_removes_both() -> void:
	var slots: Array[SkillData] = []
	var bag: Array[Resource] = [a, c, b]
	assert_eq(Loadout.fuse(slots, bag, Vector2i(Loadout.BAG, 0), Vector2i(Loadout.BAG, 2), recipes), out)
	assert_eq(bag.size(), 2)
	assert_eq(bag[0], c)


func test_fuse_fails_without_change() -> void:
	var slots: Array[SkillData] = [a, c]
	var bag: Array[Resource] = []
	assert_null(Loadout.fuse(slots, bag, Vector2i(Loadout.SLOT, 0), Vector2i(Loadout.SLOT, 1), recipes))
	assert_null(Loadout.fuse(slots, bag, Vector2i(Loadout.SLOT, 0), Vector2i(Loadout.SLOT, 0), recipes), "같은 자리")
	assert_eq(slots, [a, c] as Array[SkillData])


func test_default_run_fusions() -> void:
	var run: RunData = load("res://data/waves/run_default.tres")
	assert_eq(run.fusions.size(), 3)
	for r in run.fusions:
		assert_not_null(r.result)


func test_fuse_rejects_when_result_already_owned() -> void:
	var slots: Array[SkillData] = [a, b]
	var bag: Array[Resource] = [out.duplicate()]
	assert_null(Loadout.fuse(slots, bag, Vector2i(Loadout.SLOT, 0), Vector2i(Loadout.SLOT, 1), recipes), "결과 이미 가짐")
	assert_eq(slots, [a, b] as Array[SkillData])
	assert_true(Loadout.owns(slots, bag, &"ab"))
	assert_false(Loadout.owns(slots, bag, &"zzz"))
