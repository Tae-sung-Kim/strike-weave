class_name Keybinds
extends RefCounted
# 책임: 키 설정. 바꿀 수 있는 액션 목록, 저장 값 정리, 충돌 검사, Input Map에 적용.
# 입력 값(code) 하나로 키와 마우스 버튼을 모두 나타낸다: 양수 = 키보드 키(physical_keycode, 자판 위치), 음수 = 마우스 버튼(-button_index). 0 = 없음.
# 이동(move_to, 기본 좌클릭)도 바꿀 수 있어서 좌클릭을 다른 동작에 주면 이동이 쓰던 입력과 맞바꾼다(이동이 항상 어딘가에 남는다). 휠은 쓸 수 없다. 일시정지(Esc)는 취소 키이기도 해서 바꾸지 않는다. 이동·조준은 마우스, 패드는 따로.

const ACTIONS: Array[StringName] = [&"move_to", &"attack", &"skill_1", &"skill_2", &"skill_3", &"skill_4", &"skill_5", &"dodge", &"move_up", &"move_down", &"move_left", &"move_right"]
## 방향 이동 키(키보드 이동). 기본은 비어 있다(패드 스틱만). 기존 방향 이동 입력(move_*)에 키를 더한다.
const DIRECTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]

## 조작 방식 프리셋. 마우스 = 프로젝트 기본(빈 값), 키보드 = 이동 WASD + 평타 J + 스킬 1~5 + 회피 Space, 마우스 버튼은 안 쓴다(클릭 이동 없음, 조준은 자동/마우스).
## 값은 입력(code): 키는 자판 위치(physical_keycode), 마우스 버튼은 음수. 모두 서로 다른 입력이어야 한다(테스트가 확인).
const PRESET_MOUSE: StringName = &"mouse"
const PRESET_KEYBOARD: StringName = &"keyboard"
const PRESET_CUSTOM: StringName = &"custom"
const PRESETS: Array[StringName] = [PRESET_MOUSE, PRESET_KEYBOARD, PRESET_CUSTOM]
## 쓸 수 있는 마우스 버튼(좌클릭, 우클릭, 가운데, 옆 버튼 둘). 휠은 못 쓴다.
const MOUSE_BUTTONS: Array[int] = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]

## 프로젝트에 정해진 기본 입력(처음 apply 때 Input Map에서 읽어 둔다).
static var _defaults: Dictionary = {}


## 조작 방식 프리셋의 binds. 마우스 방식 = 비어 있음(기본). 모르는 이름은 마우스 방식.
static func preset(name: StringName) -> Dictionary:
	if name != PRESET_KEYBOARD:
		return {}
	return {"move_to": 0, "attack": KEY_J, "skill_1": KEY_1, "skill_2": KEY_2, "skill_3": KEY_3, "skill_4": KEY_4, "skill_5": KEY_5, "dodge": KEY_SPACE, "move_up": KEY_W, "move_down": KEY_S, "move_left": KEY_A, "move_right": KEY_D}


## binds가 어느 프리셋인가(둘 다 아니면 직접 설정).
static func current_preset(binds: Dictionary) -> StringName:
	if binds.is_empty():
		return PRESET_MOUSE
	return PRESET_KEYBOARD if binds == clean(preset(PRESET_KEYBOARD)) else PRESET_CUSTOM


## 쓸 수 있는 값인가: 키보드 키(양수) 또는 허용한 마우스 버튼(음수).
static func is_valid(code: int) -> bool:
	return code > 0 or (code < 0 and MOUSE_BUTTONS.has(-code))


## 저장 값 정리: 바꿀 수 있는 액션만, 쓸 수 있는 값만, 같은 값을 두 액션이 쓰면 앞의 것만 남긴다.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not raw is Dictionary:
		return out
	var used: Dictionary = {}
	for action in ACTIONS:
		var code: Variant = raw.get(String(action))
		if (code is int or code is float) and (is_valid(int(code)) or (int(code) == 0 and action == &"move_to")) and not used.has(int(code)):
			out[String(action)] = int(code)
			used[int(code)] = true
	return out


## action이 지금 쓰는 입력(binds에 없으면 기본). 없으면 0.
static func code_of(binds: Dictionary, action: StringName) -> int:
	return binds.get(String(action), default_code(action))


## code를 이미 쓰는 다른 액션(없으면 &""). 기본 입력도 센다.
static func conflict(binds: Dictionary, action: StringName, code: int) -> StringName:
	for other in ACTIONS:
		if other != action and code_of(binds, other) == code:
			return other
	return &""


## code를 action에 주고, 충돌한 다른 액션은 action이 쓰던 입력으로 맞바꾼다. 새 binds를 돌려준다(원본은 안 바꿈). 쓸 수 없는 값이면 그대로.
static func assign(binds: Dictionary, action: StringName, code: int) -> Dictionary:
	if not is_valid(code):
		return binds.duplicate()
	var other: StringName = conflict(binds, action, code)
	if other != &"" and code_of(binds, action) == 0:
		return binds.duplicate()  # 입력이 없는 동작(방향 키)은 맞바꿀 입력이 없어 다른 동작의 입력을 못 가져간다.
	var out: Dictionary = binds.duplicate()
	if other != &"":
		out[String(other)] = code_of(binds, action)
	out[String(action)] = code
	return _without_defaults(out)


## binds 중 기본과 같은 것은 뺀다(저장을 작게, 기본이 바뀌어도 따라가게).
static func _without_defaults(binds: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key in binds:
		if binds[key] != default_code(StringName(key)):
			out[key] = binds[key]
	return out


static func default_code(action: StringName) -> int:
	_ensure_defaults()
	return _defaults.get(action, 0)


## 처음 한 번 Input Map의 입력을 기본값으로 기억한다.
static func _ensure_defaults() -> void:
	if not _defaults.is_empty():
		return
	for action in ACTIONS:
		_defaults[action] = _current_code(action)


## Input Map에서 action의 키 또는 마우스 버튼 입력(키 우선, 없으면 0).
static func _current_code(action: StringName) -> int:
	var mouse: int = 0
	for event in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.physical_keycode
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button != null and mouse == 0:
			mouse = -button.button_index
	return mouse


## Input Map에 반영한다: 모든 액션을 (binds 또는 기본) 입력으로. 패드 이벤트는 그대로 둔다.
static func apply(binds: Dictionary) -> void:
	_ensure_defaults()
	for action in ACTIONS:
		var code: int = code_of(binds, action)
		if _current_code(action) == code:
			continue
		for event in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				InputMap.action_erase_event(action, event)
		if is_valid(code):  # 0 = 입력 없음(방향 키 기본)
			InputMap.action_add_event(action, _event(code))


static func _event(code: int) -> InputEvent:
	if code < 0:
		var button: InputEventMouseButton = InputEventMouseButton.new()
		button.button_index = -code as MouseButton
		return button
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = code as Key
	return key
