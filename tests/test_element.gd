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
	assert_eq(swapped.combo_tags(), [&"slash", &"water"] as Array[StringName], "속성 없음 → 물")
	assert_null(original.element, "원본 .tres는 속성 없음(룬이 속성을 정함), 복사본만 바뀜")
	assert_null(original.with_element(null).element, "null이면 속성을 뺌")


func test_element_tag_drives_affinity() -> void:
	var table: ComboTable = load("res://data/skills/combo_table.tres")
	var s: SkillData = SkillData.new()
	s.tags = [&"slash"]
	assert_eq(SkillCombo.affinity_multiplier(s.combo_tags(), &"fire", table), 1.0, "무속성은 상성 없음")
	s.element = water
	assert_gt(SkillCombo.affinity_multiplier(s.combo_tags(), &"fire", table), 1.0, "물 룬이면 불 적에게 강함")


func test_element_only_skill_counts_as_skill() -> void:
	var bolt: SkillData = (load("res://data/skills/magic_bolt.tres") as SkillData).duplicate()
	bolt.tags = []
	bolt.element = fire
	assert_false(bolt.combo_tags().is_empty(), "스킬 태그가 없어도 속성 태그로 콤보·스킬 판정")


func test_wind_earth_ice_data() -> void:
	var table: ComboTable = load("res://data/skills/combo_table.tres")
	assert_gt(SkillCombo.affinity_multiplier([&"wind"] as Array[StringName], &"earth", table), 1.0, "바람 > 땅")
	assert_lt(SkillCombo.affinity_multiplier([&"earth"] as Array[StringName], &"wind", table), 1.0)
	assert_almost_eq(SkillCombo.affinity_multiplier([&"wind"] as Array[StringName], &"fire", table), 1.0, 0.001, "기존 순환과 무관")
	var wind: ElementData = load("res://data/elements/wind.tres")
	assert_gt(wind.knockback_add, 0.0)
	var earth: ElementData = load("res://data/elements/earth.tres")
	assert_eq(earth.effects[0].kind, StatusEffect.Kind.CRACK)
	var tracker: StatusTracker = StatusTracker.new()
	tracker.apply(earth.effects[0], 10)
	var tags: Array[StringName] = []
	tracker.append_tags(tags)
	assert_true(tags.has(&"cracked"), "균열 상태 태그가 콤보 앞 태그로 붙음")


func test_poison_affinity() -> void:
	var table: ComboTable = load("res://data/skills/combo_table.tres")
	assert_gt(SkillCombo.affinity_multiplier([&"poison"] as Array[StringName], &"water", table), 1.0, "독 > 물")
	assert_lt(SkillCombo.affinity_multiplier([&"water"] as Array[StringName], &"poison", table), 1.0, "물 < 독")
	assert_gt(SkillCombo.affinity_multiplier([&"fire"] as Array[StringName], &"poison", table), 1.0, "불 > 독")
	assert_lt(SkillCombo.affinity_multiplier([&"poison"] as Array[StringName], &"fire", table), 1.0, "독 < 불")
