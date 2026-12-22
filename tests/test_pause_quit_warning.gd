extends GutTest
# 일시정지 그만두기 안내 문구(순수 계산).

const PauseMenuScript: Script = preload("res://scenes/ui/pause_menu.gd")


func test_nothing_at_risk_shows_nothing() -> void:
	assert_eq(PauseMenuScript.quit_warning(0, 0, "L %s", "G%s", "I%d"), "")


func test_gold_and_items_are_listed() -> void:
	assert_eq(PauseMenuScript.quit_warning(16, 2, "L %s", "G%s", "I%d"), "L G+16 · I2")
	assert_eq(PauseMenuScript.quit_warning(0, 1, "L %s", "G%s", "I%d"), "L I1")
