class_name Padbinds
extends RefCounted
# 책임: 게임패드 버튼 설정. 바꿀 수 있는 동작, 저장 값 정리, 충돌 검사(맞바꿈), Input Map에 적용. 키보드·마우스는 Keybinds.
# 입력 값(code): 0~14 = 패드 버튼 번호(JoyButton), 100 + 축 = 트리거(L2 = 104, R2 = 105). 이동·조준 스틱, Start(일시정지)는 고정이다.
# 규칙은 Keybinds와 같다: 값은 서로 달라야 하고, 이미 쓰는 입력을 고르면 서로 맞바꾼다. 모든 동작이 기본값을 가진다.

const ACTIONS: Array[StringName] = [&"attack", &"skill_1", &"skill_2", &"skill_3", &"skill_4", &"skill_5", &"dodge"]
const TRIGGER_BASE: int = 100
## 쓸 수 있는 입력: A B X Y, 스틱 누르기, 어깨 버튼, 십자키, 두 트리거. (Back·Guide·Start는 뺀다.)
const ALLOWED: Array[int] = [0, 1, 2, 3, 7, 8, 9, 10, 11, 12, 13, 14, 104, 105]

static var _defaults: Dictionary = {}


static func is_valid(code: int) -> bool:
	return ALLOWED.has(code)


## 저장 값 정리: 바꿀 수 있는 동작만, 쓸 수 있는 입력만, 같은 입력은 앞의 동작만.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not raw is Dictionary:
		return out
	var used: Dictionary = {}
	for action in ACTIONS:
		var code: Variant = raw.get(String(action))
		if (code is int or code is float) and is_valid(int(code)) and not used.has(int(code)):
			out[String(action)] = int(code)
			used[int(code)] = true
	return out


static func code_of(binds: Dictionary, action: StringName) -> int:
	return binds.get(String(action), default_code(action))


static func conflict(binds: Dictionary, action: StringName, code: int) -> StringName:
	for other in ACTIONS:
		if other != action and code_of(binds, other) == code:
			return other
	return &""


## code를 action에 주고, 충돌한 동작은 action이 쓰던 입력을 받는다. 새 binds를 돌려준다(원본은 안 바꿈). 쓸 수 없는 값이면 그대로.
static func assign(binds: Dictionary, action: StringName, code: int) -> Dictionary:
	if not is_valid(code):
		return binds.duplicate()
	var out: Dictionary = binds.duplicate()
	var other: StringName = conflict(binds, action, code)
	if other != &"":
		out[String(other)] = code_of(binds, action)
	out[String(action)] = code
	var kept: Dictionary = {}
	for key in out:
		if out[key] != default_code(StringName(key)):
			kept[key] = out[key]
	return kept


static func default_code(action: StringName) -> int:
	if _defaults.is_empty():
		for a in ACTIONS:
			_defaults[a] = _current_code(a)
	return _defaults.get(action, -1)


## Input Map에서 action의 패드 입력(버튼 번호 또는 100 + 트리거 축). 없으면 -1.
static func _current_code(action: StringName) -> int:
	for event in InputMap.action_get_events(action):
		var button: InputEventJoypadButton = event as InputEventJoypadButton
		if button != null:
			return button.button_index
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if motion != null and (motion.axis == JOY_AXIS_TRIGGER_LEFT or motion.axis == JOY_AXIS_TRIGGER_RIGHT):
			return TRIGGER_BASE + motion.axis
	return -1


## Input Map에 반영한다: 모든 동작을 (binds 또는 기본) 패드 입력으로. 키보드·마우스 이벤트는 그대로 둔다.
static func apply(binds: Dictionary) -> void:
	default_code(&"attack")
	for action in ACTIONS:
		var code: int = code_of(binds, action)
		if not is_valid(code) or _current_code(action) == code:
			continue
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
		InputMap.action_add_event(action, _event(code))


static func _event(code: int) -> InputEvent:
	if code >= TRIGGER_BASE:
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = (code - TRIGGER_BASE) as JoyAxis
		motion.axis_value = 1.0
		return motion
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.button_index = code as JoyButton
	return button


## 입력 이벤트에서 code를 읽는다(버튼 누름, 트리거를 반쯤 넘게 당김). 해당 없으면 -1.
static func code_from_event(event: InputEvent) -> int:
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null and button.pressed:
		return button.button_index
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null and (motion.axis == JOY_AXIS_TRIGGER_LEFT or motion.axis == JOY_AXIS_TRIGGER_RIGHT) and motion.axis_value > 0.7:
		return TRIGGER_BASE + motion.axis
	return -1
