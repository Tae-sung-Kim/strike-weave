extends GutTest


func test_release_then_acquire_reuses_the_same_label() -> void:
	var parent: Node = Node.new()
	add_child_autofree(parent)
	var pool: LabelPool = LabelPool.new()
	var a: Label = pool.acquire(parent, 2)
	assert_eq(a.get_theme_constant("outline_size"), 2)
	assert_eq(a.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	pool.release(a)
	assert_false(a.visible)
	var b: Label = pool.acquire(parent, 2)
	assert_same(a, b)
	assert_true(b.visible)
	assert_eq(parent.get_child_count(), 1, "새로 만들지 않는다")


func test_ui_pop_starts_small_and_transparent_and_replaces_previous() -> void:
	var host: Control = Control.new()
	add_child_autofree(host)
	var root: Control = Control.new()
	root.size = Vector2(100, 50)
	host.add_child(root)
	var first: Tween = UiPop.play(host, root, null, 0.9, 0.2)
	assert_eq(root.scale, Vector2.ONE * 0.9)
	assert_eq(root.modulate.a, 0.0)
	var second: Tween = UiPop.play(host, root, first, 0.9, 0.2)
	assert_false(first.is_valid(), "이전 Tween은 꺼진다")
	assert_true(second.is_valid())
