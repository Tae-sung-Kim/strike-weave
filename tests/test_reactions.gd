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
	assert_true(Reactions.find([] as Array[StringName], [&"베기", &"물"] as Array[StringName], table.reactions).is_empty())


func test_steam_burn_then_water() -> void:
	var found: Array[ReactionRule] = Reactions.find([&"화상"] as Array[StringName], [&"베기", &"물"] as Array[StringName], table.reactions)
	assert_eq(_names(found), ["증기 폭발"] as Array[String])
	assert_true(found[0].consume_status, "화상이 꺼짐")
	assert_gt(found[0].radius, 0.0)
	assert_gt(found[0].splash_ratio, 0.0)


func test_shock_spread_chill_then_lightning() -> void:
	var found: Array[ReactionRule] = Reactions.find([&"빙결"] as Array[StringName], [&"번개"] as Array[StringName], table.reactions)
	assert_eq(_names(found), ["감전 확산"] as Array[String])
	assert_not_null(found[0].splash_status, "주변에 감전")


func test_melt_doubles_and_consumes() -> void:
	var found: Array[ReactionRule] = Reactions.find([&"빙결"] as Array[StringName], [&"불"] as Array[StringName], table.reactions)
	assert_eq(_names(found), ["융해"] as Array[String])
	assert_almost_eq(Reactions.multiplier(found), 2.0, 0.001)
	assert_true(found[0].consume_status)


func test_wrong_order_no_reaction() -> void:
	assert_true(Reactions.find([&"감전"] as Array[StringName], [&"물"] as Array[StringName], table.reactions).is_empty(), "규칙에 없는 짝")


func test_multiplier_empty_is_one() -> void:
	assert_eq(Reactions.multiplier([] as Array[ReactionRule]), 1.0)
