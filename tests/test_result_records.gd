extends GutTest
# 결과 창의 기록 글자(record_block): 신기록, 갱신된 단계 기록, 마지막으로 깬 단계.

var _screen: Node


func before_each() -> void:
	_screen = load("res://scenes/ui/result_screen.tscn").instantiate()
	add_child_autofree(_screen)


func test_no_clears_shows_nothing() -> void:
	_screen._result = {"record_unit": "RECORD_UNIT_STAGE", "record_hits": [], "last_clear": [0, -1.0]}
	assert_eq(_screen.record_block(), "")


func test_new_best_and_hits_are_listed_with_time() -> void:
	_screen._result = {"new_best": true, "record_unit": "RECORD_UNIT_STAGE", "record_hits": [[3, 75.0]], "last_clear": [3, 75.0]}
	var text: String = _screen.record_block()
	assert_string_contains(text, tr("RESULT_NEW_RECORD"))
	assert_string_contains(text, "1:15")


func test_clear_without_new_record_still_shows_last_cleared_time() -> void:
	_screen._result = {"new_best": false, "record_unit": "RECORD_UNIT_STAGE", "record_hits": [], "last_clear": [2, 30.0]}
	assert_string_contains(_screen.record_block(), "0:30")
