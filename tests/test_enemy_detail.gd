extends GutTest
# EnemyDetail: 몸에 입체감(꼭짓점 색 그라데이션, 빛 선, 반사 조각)을 칠한다.

const Detail = preload("res://scenes/enemies/enemy_detail.gd")


func _body() -> Polygon2D:
	var body: Polygon2D = Polygon2D.new()
	body.color = Color(0.8, 0.8, 0.8)
	body.polygon = PackedVector2Array([Vector2(0, -8), Vector2(6, -4), Vector2(8, 2), Vector2(4, 7), Vector2(-4, 7), Vector2(-8, 2), Vector2(-6, -4)])
	add_child_autofree(body)
	return body


func test_top_left_is_lighter_than_bottom_right() -> void:
	var rect: Rect2 = Rect2(-8, -8, 16, 15)
	var cols: PackedColorArray = Detail.shaded_colors(PackedVector2Array([Vector2(-6, -6), Vector2(6, 6)]), Color(0.5, 0.5, 0.5), rect)
	assert_gt(cols[0].r, cols[1].r)
	assert_gt(cols[0].r, 0.5, "빛 쪽은 몸 색보다 밝다")
	assert_lt(cols[1].r, 0.5, "그늘 쪽은 어둡다")


func test_tint_hue_is_kept_by_shading() -> void:
	var cols: PackedColorArray = Detail.shaded_colors(PackedVector2Array([Vector2(0, 0)]), Color(0.8, 0.4, 0.2), Rect2(-8, -8, 16, 16))
	assert_almost_eq(cols[0].g / cols[0].r, 0.5, 0.001)
	assert_almost_eq(cols[0].b / cols[0].r, 0.25, 0.001)


func test_refresh_fills_vertex_colors_and_is_idempotent() -> void:
	var body: Polygon2D = _body()
	Detail.refresh(body)
	Detail.refresh(body)
	assert_eq(body.vertex_colors.size(), body.polygon.size())
	assert_eq(body.get_children().filter(func(c: Node) -> bool: return c.name == "Rim").size(), 1, "다시 불러도 빛 선은 하나")
	assert_eq(body.get_children().filter(func(c: Node) -> bool: return c.name == "Gloss").size(), 1)


func test_refresh_without_gloss_and_skips_face_parts() -> void:
	var body: Polygon2D = _body()
	var horn: Polygon2D = Polygon2D.new()
	horn.name = "HornL"
	horn.polygon = PackedVector2Array([Vector2(-6, -4), Vector2(-3, -6), Vector2(-9, -11)])
	body.add_child(horn)
	var mouth: Polygon2D = Polygon2D.new()
	mouth.name = "Mouth"
	mouth.polygon = PackedVector2Array([Vector2(-4, 3), Vector2(4, 3), Vector2(0, 6)])
	body.add_child(mouth)
	Detail.refresh(body, false)
	assert_null(body.get_node_or_null("Gloss"), "gloss=false면 반사 조각 없음")
	assert_eq(horn.vertex_colors.size(), 3, "뿔은 같은 빛으로 칠한다")
	assert_eq(mouth.vertex_colors.size(), 0, "입은 건드리지 않는다")


func test_degenerate_polygon_is_ignored() -> void:
	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(0, 0), Vector2(1, 1)])
	add_child_autofree(body)
	Detail.refresh(body)
	assert_eq(body.get_child_count(), 0)
