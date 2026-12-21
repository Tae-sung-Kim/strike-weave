extends GutTest
# 반발 결계: 막기에 성공하면 내 주변을 한 번 친다(막기마다 한 번). 일반 막기는 치지 않는다.


func _player() -> Player:
	var p: Player = load("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(p)
	await get_tree().physics_frame
	return p


func test_counter_fires_once_per_block() -> void:
	var p: Player = await _player()
	var ward: SkillData = load("res://data/skills/repulse_ward.tres")
	assert_true(ward.block_counter)
	p.caster.use(ward, 0.0)
	assert_false(p.caster._countered)
	assert_true(p.caster.try_block(p.global_position + Vector2(-20, 0), 0.0), "360도라 뒤에서 와도 막는다")
	assert_true(p.caster._countered, "처음 막으면 터진다")
	assert_true(p.caster.try_block(p.global_position + Vector2(20, 0), 0.0), "두 번째도 막는다")
	p.caster.use(ward, 0.0)
	assert_false(p.caster._countered, "새 막기에서 다시 한 번")


func test_plain_block_does_not_counter() -> void:
	var p: Player = await _player()
	p.caster.use(load("res://data/skills/arcane_barrier.tres"), 0.0)
	assert_true(p.caster.try_block(p.global_position + Vector2(20, 0), 0.0))
	assert_false(p.caster._countered)
