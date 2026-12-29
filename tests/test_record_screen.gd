extends GutTest
# 기록 창: 가장 긴 영어 기록 줄도 창 안에 들어온다.


func test_widest_english_row_fits_panel() -> void:
	var data: Dictionary = SaveManager.data
	var locale: String = TranslationServer.get_locale()
	SaveManager.data = SaveData.defaults()
	TranslationServer.set_locale("en")
	var screen: RecordScreen = (load("res://scenes/ui/record_screen.tscn") as PackedScene).instantiate()
	add_child_autofree(screen)
	screen.open()
	screen.list.add_child(screen._row_card(0, {"progress": 100, "time": 754.0, "kills": 1234, "weapon": "sniper", "tier": 10, "victory": true, "date": "2026-12-29 00:10"}, false))
	await wait_process_frames(3)
	var panel: Control = screen.get_node("Root/Panel")
	var back: Control = screen.get_node("Root/Back")
	assert_lte(panel.get_global_rect().end.x, back.get_global_rect().end.x, "창 밖으로 나가지 않는다")
	SaveManager.data = data
	TranslationServer.set_locale(locale)
