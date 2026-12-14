extends GutTest
# 무기 창: 어떤 무기를 골라도(한국어·영어) 창 폭이 그대로여야 한다(내용이 넓어져 창이 늘어나지 않게).

const PANEL_WIDTH: float = 472.0


func _check(locale: String) -> void:
	var old: String = TranslationServer.get_locale()
	TranslationServer.set_locale(locale)
	var screen: WeaponScreen = load("res://scenes/ui/weapon_screen.tscn").instantiate()
	add_child_autofree(screen)
	await wait_process_frames(2)
	screen.open()
	for w in screen.run.weapons:
		screen._viewed = w
		screen._refresh()
		await wait_process_frames(2)
		var panel: Control = screen.get_node("Root/Panel")
		assert_eq(panel.size.x, PANEL_WIDTH, "%s %s 폭 고정" % [locale, w.id])
		assert_lte(panel.get_combined_minimum_size().x, PANEL_WIDTH, "%s %s 내용이 창보다 넓지 않음" % [locale, w.id])
	TranslationServer.set_locale(old)


func test_width_is_fixed_in_korean() -> void:
	await _check("ko")


func test_width_is_fixed_in_english() -> void:
	await _check("en")
