class_name InputHint
extends RefCounted
# 순수 함수: 화면에 보여 줄 입력 이름. 키보드면 키 글자, 패드면 버튼 이름(Xbox 배치, PlayStation 패드면 ×○□△).
# 액션 이름만 받아 Input Map에서 읽으므로 키를 바꿔도 표시가 따라간다.

const XBOX_BUTTONS: Dictionary = {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "LS", 8: "RS", 9: "LB", 10: "RB", 11: "↑", 12: "↓", 13: "←", 14: "→"}
const PS_BUTTONS: Dictionary = {0: "×", 1: "○", 2: "□", 3: "△", 4: "Share", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 11: "↑", 12: "↓", 13: "←", 14: "→"}
const PS_WORDS: Array[String] = ["playstation", "ps3", "ps4", "ps5", "dualshock", "dualsense", "sony"]


## 연결된 첫 패드의 이름(없으면 빈 글자).
static func joy_name() -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	return Input.get_joy_name(pads[0]) if not pads.is_empty() else ""


static func is_playstation(name: String) -> bool:
	var lower: String = name.to_lower()
	for word in PS_WORDS:
		if lower.contains(word):
			return true
	return false


## action의 입력 이름. pad = true면 패드 이벤트를, 아니면 키 이벤트를 찾는다. 없으면 "?".
static func text(action: StringName, pad: bool, joy: String = "") -> String:
	var ps: bool = is_playstation(joy)
	for event in InputMap.action_get_events(action):
		if pad:
			var button: InputEventJoypadButton = event as InputEventJoypadButton
			if button != null:
				return (PS_BUTTONS if ps else XBOX_BUTTONS).get(button.button_index, "?")
			var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
			if motion != null and motion.axis == JOY_AXIS_TRIGGER_LEFT:
				return "L2" if ps else "LT"
			if motion != null and motion.axis == JOY_AXIS_TRIGGER_RIGHT:
				return "R2" if ps else "RT"
		else:
			var key: InputEventKey = event as InputEventKey
			if key != null:
				return key.as_text_physical_keycode()
			var mouse: InputEventMouseButton = event as InputEventMouseButton
			if mouse != null:
				return TranslationServer.translate("KEY_MOUSE_%d" % mouse.button_index)
	return "?"
