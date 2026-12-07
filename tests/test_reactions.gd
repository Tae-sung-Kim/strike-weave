extends GutTest
# 속성 반응(Reactions.find·multiplier)과 데이터의 반응 3개.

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
	assert_true(Reactions.find([&"shock"] as Array[StringName], [&"water"] as Array[StringName], table.reactions).is_empty(), "규칙에 없는 짝")


func test_multiplier_empty_is_one() -> void:
	assert_eq(Reactions.multiplier([] as Array[ReactionRule]), 1.0)
