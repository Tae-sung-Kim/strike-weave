extends GutTest
# 속성 룬 분리: 스킬 태그 + 속성 태그, 바꿔 끼우기, 상성.

var fire: ElementData
var water: ElementData


func before_each() -> void:
	fire = load("res://data/elements/fire.tres")
	water = load("res://data/elements/water.tres")


func test_no_element_keeps_skill_tags_and_color() -> void:
	var s: SkillData = SkillData.new()
	s.tags = [&"slash"]
	s.effect_color = Color.RED
	assert_eq(s.combo_tags(), [&"slash"] as Array[StringName])
	assert_eq(s.color(), Color.RED)


func test_element_adds_tag_and_color() -> void:
	var s: SkillData = SkillData.new()
	s.tags = [&"thrust"]
	s.element = fire
	assert_eq(s.combo_tags(), [&"thrust", &"fire"] as Array[StringName])
	assert_eq(s.color(), fire.color)
	assert_eq(s.tags, [&"thrust"] as Array[StringName], "스킬 태그 자체는 그대로")


func test_with_element_swaps_on_copy_only() -> void:
	var original: SkillData = load("res://data/skills/fire_slash.tres")
	var swapped: SkillData = original.with_element(water)
	assert_eq(swapped.combo_tags(), [&"slash", &"water"] as Array[StringName], "불 → 물로 바뀜")
	assert_eq(original.element, fire, "원본 .tres는 그대로")
	assert_null(original.with_element(null).element, "null이면 속성을 뺌")


func test_element_tag_drives_affinity() -> void:
	var table: ComboTable = load("res://data/skills/combo_table.tres")
	var s: SkillData = SkillData.new()
	s.tags = [&"slash"]
	assert_eq(SkillCombo.affinity_multiplier(s.combo_tags(), &"fire", table), 1.0, "무속성은 상성 없음")
	s.element = water
	assert_gt(SkillCombo.affinity_multiplier(s.combo_tags(), &"fire", table), 1.0, "물 룬이면 불 적에게 강함")


func test_element_only_skill_counts_as_skill() -> void:
	var bolt: SkillData = load("res://data/skills/magic_bolt.tres")
	assert_true(bolt.tags.is_empty(), "마법탄은 스킬 태그 없음")
	assert_false(bolt.combo_tags().is_empty(), "번개 속성 태그로 콤보·스킬 판정")
