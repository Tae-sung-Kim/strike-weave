extends GutTest
# 버튼 눌림 손맛: 처음 누를 때(트윈 메타가 아직 없을 때) 오류 없이 트윈이 만들어진다.


func test_press_without_existing_tween_meta_does_not_error() -> void:
	var button: Button = Button.new()
	add_child_autofree(button)
	assert_false(button.has_meta(ButtonFeel.TWEEN_META))
	ButtonFeel._press(button)
	assert_true(button.has_meta(ButtonFeel.TWEEN_META))
	ButtonFeel._release(button)
