class_name PadMenuInput
extends RefCounted
# 이 Godot 빌드의 기본 ui_accept·ui_cancel에는 패드 버튼이 없어서(D-패드·스틱 이동만 있음) 메뉴를 패드로 확인·취소할 수 없다.
# 시작할 때 한 번 A = 확인, B = 취소를 더한다(이미 있으면 건너뛴다).


static func ensure() -> void:
	_add(&"ui_accept", JOY_BUTTON_A)
	_add(&"ui_cancel", JOY_BUTTON_B)


static func _add(action: StringName, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		var pad: InputEventJoypadButton = event as InputEventJoypadButton
		if pad != null and pad.button_index == button:
			return
	var added: InputEventJoypadButton = InputEventJoypadButton.new()
	added.button_index = button
	InputMap.action_add_event(action, added)
