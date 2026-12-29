extends GutTest
# 속성에 따라 얼굴이 바뀌고, 속성이 없으면 씬 원래 모습으로 되돌아온다(풀에서 재사용).

func _body() -> Node2D:
	var enemy: Node = load("res://scenes/enemies/enemy_charger.tscn").instantiate()
	enemy.data = load("res://data/enemies/charger.tres")
	add_child_autofree(enemy)
	return enemy.get_node("Visual/Body")


func test_cute_hides_fangs_and_restores() -> void:
	var body: Node2D = _body()
	var style: EnemyStyle = EnemyStyle.new(body)
	var fang: Polygon2D = body.get_node("FangL")
	var eye: Polygon2D = body.get_node("Eyes/EyeL")
	var eye_polygon: PackedVector2Array = eye.polygon
	style.apply(&"water")
	assert_false(fang.visible, "귀여운 얼굴에는 송곳니 없음")
	assert_ne(eye.polygon, eye_polygon, "눈이 동그랗게")
	style.apply(&"")
	assert_true(fang.visible, "속성 없으면 되돌아옴")
	assert_eq(eye.polygon, eye_polygon)


func test_fire_adds_decor_only_while_fire() -> void:
	var body: Node2D = _body()
	var style: EnemyStyle = EnemyStyle.new(body)
	style.apply(&"fire")
	var decor: Node2D = body.get_node("Stylefire")
	assert_true(decor.visible)
	style.apply(&"water")
	assert_false(decor.visible)


func test_boss_without_pupils_keeps_face_and_single_brow() -> void:
	for id in ["boss_chain", "rush_dash", "rush_summon"]:
		var enemy: Node = load("res://data/enemies/%s.tres" % id).scene.instantiate()
		enemy.data = load("res://data/enemies/%s.tres" % id)
		add_child_autofree(enemy)
		var body: Node2D = enemy.get_node("Visual/Body")
		var eye: Polygon2D = body.get_node("Eyes/EyeL")
		var eye_polygon: PackedVector2Array = eye.polygon
		var brow: Polygon2D = body.get_node_or_null("BrowL")
		var style: EnemyStyle = EnemyStyle.new(body)
		style.apply(&"water")
		assert_eq(eye.polygon, eye_polygon, "%s: 눈동자가 없으면 눈을 바꾸지 않는다" % id)
		if brow != null:
			assert_true(brow.visible)
			style.apply(&"fire")
			assert_false(brow.visible, "%s: 장식 눈썹과 겹치지 않는다" % id)
			style.apply(&"")
			assert_true(brow.visible)
