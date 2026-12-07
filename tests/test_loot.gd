extends GutTest
# 드랍 판정(Loot.roll).

var rng: RandomNumberGenerator
var slash: SkillData
var thrust: SkillData
var fire: ElementData


func before_each() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 7
	slash = load("res://data/skills/slash.tres")
	thrust = load("res://data/skills/thrust.tres")
	fire = load("res://data/elements/fire.tres")


func test_zero_chance_drops_nothing() -> void:
	for i in 50:
		assert_null(Loot.roll(0.0, [slash], {}, [fire], 0.5, rng))


func test_full_chance_always_drops() -> void:
	for i in 50:
		assert_not_null(Loot.roll(1.0, [slash], {}, [fire], 0.5, rng))


func test_owned_skill_not_dropped() -> void:
	for i in 50:
		var item: Resource = Loot.roll(1.0, [slash, thrust], {&"slash": true}, [] as Array[ElementData], 0.0, rng)
		assert_eq(item, thrust, "가진 베기는 안 나옴")


func test_rune_ratio_and_fallbacks() -> void:
	assert_eq(Loot.roll(1.0, [slash], {}, [fire], 1.0, rng), fire, "비율 1이면 룬")
	assert_eq(Loot.roll(1.0, [slash], {}, [fire], 0.0, rng), slash, "비율 0이면 스킬")
	assert_eq(Loot.roll(1.0, [slash], {&"slash": true}, [fire], 0.0, rng), fire, "줄 스킬이 없으면 룬")
	assert_null(Loot.roll(1.0, [slash], {&"slash": true}, [] as Array[ElementData], 0.0, rng), "둘 다 없으면 없음")
