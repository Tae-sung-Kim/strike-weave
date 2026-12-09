extends GutTest


func test_default_feel_loads_with_spec_defaults() -> void:
	var c: FeelConfig = load("res://data/feel/default_feel.tres")
	assert_almost_eq(c.hitstop_light, 0.05, 0.0001)
	assert_almost_eq(c.hitstop_heavy, 0.08, 0.0001)
	assert_almost_eq(c.hitstop_finisher, 0.12, 0.0001)
	assert_almost_eq(c.hit_flash_duration, 0.06, 0.0001)
	assert_almost_eq(c.shake_strength, 3.0, 0.0001)


func test_feel_autoload_has_config() -> void:
	assert_not_null(Feel.config)


func test_panel_makes_one_row_per_float() -> void:
	var panel: DebugFeelPanel = (load("res://scenes/ui/debug_feel_panel.tscn") as PackedScene).instantiate()
	add_child_autofree(panel)
	var floats: int = 0
	for p in Feel.config.get_property_list():
		if p["type"] == TYPE_FLOAT and (p["usage"] & PROPERTY_USAGE_EDITOR):
			floats += 1
	assert_eq(panel._rows.get_child_count(), floats)
