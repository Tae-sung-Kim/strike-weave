extends GutTest
# 속성 반응(Reactions.find·multiplier)과 데이터의 반응들.

var table: ComboTable


func before_each() -> void:
	table = load("res://data/skills/combo_table.tres")


func _names(found: Array[ReactionRule]) -> Array[String]:
	var result: Array[String] = []
	for r in found:
		result.append(r.display_name)
	return result


func test_no_status_no_reaction() -> void:
	assert_true(Reactions.find([] as Array[StringName], [&"slash", &"water"] as Array[StringName], table.reactions).is_empty())


func test_steam_burn_then_water() -> void:
	var found: Array[ReactionRule] = Reactions.find([&"burn"] as Array[StringName], [&"slash", &"water"] as Array[StringName], table.reactions)
	assert_eq(_names(found), ["REACTION_STEAM"] as Array[String])
	assert_true(found[0].consume_status, "화상이 꺼짐")
	assert_gt(found[0].radius, 0.0)
	assert_gt(found[0].splash_ratio, 0.0)


func test_shock_spread_chill_then_lightning() -> void:
	var found: Array[ReactionRule] = Reactions.find([&"frozen"] as Array[StringName], [&"lightning"] as Array[StringName], table.reactions)
	assert_eq(_names(found), ["REACTION_SPREAD"] as Array[String])
	assert_not_null(found[0].splash_status, "주변에 감전")


func test_melt_doubles_and_consumes() -> void:
	var found: Array[ReactionRule] = Reactions.find([&"frozen"] as Array[StringName], [&"fire"] as Array[StringName], table.reactions)
	assert_eq(_names(found), ["REACTION_MELT"] as Array[String])
	assert_almost_eq(Reactions.multiplier(found), 2.0, 0.001)
	assert_true(found[0].consume_status)


func test_wrong_order_no_reaction() -> void:
	assert_true(Reactions.find([&"burn"] as Array[StringName], [&"lightning"] as Array[StringName], table.reactions).is_empty(), "규칙에 없는 짝")


func test_multiplier_empty_is_one() -> void:
	assert_eq(Reactions.multiplier([] as Array[ReactionRule]), 1.0)


func test_every_status_element_pair_has_at_most_one_reaction_and_valid_values() -> void:
	var seen: Dictionary = {}
	for r in table.reactions:
		var key: String = "%s+%s" % [r.status_tag, r.element_tag]
		assert_false(seen.has(key), "중복 반응 %s" % key)
		seen[key] = true
		assert_true(r.multiplier > 0.0 and r.splash_ratio >= 0.0 and r.radius >= 0.0, key)
		assert_true(r.radius > 0.0 or (r.splash_ratio == 0.0 and r.splash_status == null), "%s: 범위 없이 주변 효과" % key)
	assert_gte(table.reactions.size(), 24)


func test_wind_leaves_gust_and_gust_reacts_with_other_elements() -> void:
	var wind: ElementData = load("res://data/elements/wind.tres")
	assert_eq(wind.effects.size(), 1)
	assert_eq(wind.effects[0].tag, &"gust")
	for el in [&"fire", &"lightning", &"water", &"earth", &"poison"]:
		assert_eq(Reactions.find([&"gust"] as Array[StringName], [el] as Array[StringName], table.reactions).size(), 1, "기류 + %s" % el)


func test_fused_rune_counts_as_its_component_elements() -> void:
	var magma: ElementData = load("res://data/elements/magma.tres")
	var skill: SkillData = SkillData.new()
	skill.element = magma
	var tags: Array[StringName] = skill.combo_tags()
	assert_true(tags.has(&"magma") and tags.has(&"fire") and tags.has(&"earth"))
	var found: Array[ReactionRule] = Reactions.find([&"frozen"] as Array[StringName], tags, table.reactions)
	assert_eq(_names(found).size(), 2, "마그마는 융해(불)와 파쇄(땅)를 둘 다")


func test_every_fused_rune_has_components_and_only_basic_tags() -> void:
	var basics: Array[StringName] = [&"fire", &"water", &"lightning", &"wind", &"earth", &"poison"]
	var run: RunData = load("res://data/waves/run_default.tres")
	for recipe in run.rune_fusions:
		var e: ElementData = recipe.result
		assert_false(e.components.is_empty(), "%s 재료 속성" % e.id)
		for part in e.components:
			assert_true(basics.has(part), "%s: %s는 기본 속성" % [e.id, part])
