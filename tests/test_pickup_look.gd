extends GutTest
# 바닥 아이템은 종류마다 모양이 다르고, 보스 전리품만 특별 연출(TrophyFx)이 붙는다.

const RUN: RunData = preload("res://data/waves/run_default.tres")


func _spawn(item: Resource) -> Pickup:
	var p: Pickup = load("res://scenes/arena/pickup.tscn").instantiate()
	add_child_autofree(p)
	p.setup(item, Vector2.ZERO)
	return p


func test_each_kind_has_its_own_shape() -> void:
	var rune: Pickup = _spawn(RUN.drop_runes[0])
	var skill: Pickup = _spawn(RUN.skill_pool[0])
	var acc: Pickup = _spawn(Loot.accessories_of(RUN.accessories, false)[0])
	assert_ne(rune.gem.polygon.size(), skill.gem.polygon.size())
	assert_true(skill.gem.has_node("Mark"))
	assert_true(acc.gem.has_node("Band"))
	assert_false(rune.gem.has_node("Band"))


func test_only_trophies_get_special_fx() -> void:
	assert_false(_spawn(RUN.skill_pool[0]).visual.has_node("TrophyFx"))
	assert_false(_spawn(Loot.accessories_of(RUN.accessories, false)[0]).visual.has_node("TrophyFx"))
	assert_true(_spawn(RUN.trophy_skills[0]).visual.has_node("TrophyFx"))
	assert_true(_spawn(Loot.accessories_of(RUN.accessories, true)[0]).visual.has_node("TrophyFx"))


func test_name_text_is_drawn_above_obstacles() -> void:
	var p: Pickup = _spawn(RUN.drop_runes[0])
	p.collect()
	assert_eq((p.get_child(p.get_child_count() - 1) as Label).z_index, Pickup.TEXT_Z)
