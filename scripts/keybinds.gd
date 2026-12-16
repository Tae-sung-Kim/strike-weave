class_name Keybinds
extends RefCounted
# 책임: 키 설정. 바꿀 수 있는 액션 목록, 저장 값 정리, 충돌 검사, Input Map에 적용. 키는 physical_keycode(자판 위치)로 저장한다.
# 일시정지(Esc)는 키 입력을 취소하는 키이기도 해서 바꾸지 않는다. 이동·조준은 마우스, 패드는 따로.

const ACTIONS: Array[StringName] = [&"attack", &"skill_1", &"skill_2", &"skill_3", &"skill_4", &"skill_5", &"dodge"]

## 프로젝트에 정해진 기본 키(처음 apply 때 Input Map에서 읽어 둔다).
static var _defaults: Dictionary = {}


## 저장 값 정리: 바꿀 수 있는 액션만, 1 이상 정수 키만, 같은 키를 두 액션이 쓰면 앞의 것만 남긴다.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not raw is Dictionary:
		return out
	var used: Dictionary = {}
	for action in ACTIONS:
		var code: Variant = raw.get(String(action))
		if (code is int or code is float) and int(code) > 0 and not used.has(int(code)):
			out[String(action)] = int(code)
			used[int(code)] = true
	return out


## action이 지금 쓰는 키(binds에 없으면 기본 키). 없으면 0.
static func code_of(binds: Dictionary, action: StringName) -> int:
	return binds.get(String(action), default_code(action))


## code를 이미 쓰는 다른 액션(없으면 &""). 기본 키도 센다.
static func conflict(binds: Dictionary, action: StringName, code: int) -> StringName:
	for other in ACTIONS:
		if other != action and code_of(binds, other) == code:
			return other
	return &""


## code를 action에 주고, 충돌한 다른 액션은 action이 쓰던 키로 맞바꾼다. 새 binds를 돌려준다(원본은 안 바꿈).
static func assign(binds: Dictionary, action: StringName, code: int) -> Dictionary:
	var out: Dictionary = binds.duplicate()
	var other: StringName = conflict(binds, action, code)
	if other != &"" and code_of(binds, action) <= 0:
		return binds.duplicate()  # 키가 없는(마우스만 쓰는) 액션은 맞바꿀 키가 없어 다른 액션이 쓰는 키를 못 가져간다.
	if other != &"":
		out[String(other)] = code_of(binds, action)
	out[String(action)] = code
	return clean_keep(out)


## binds 중 기본 키와 같은 것은 뺀다(저장을 작게, 기본 키가 바뀌어도 따라가게).
static func clean_keep(binds: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key in binds:
		if binds[key] != default_code(StringName(key)):
			out[key] = binds[key]
	return out


static func default_code(action: StringName) -> int:
	_ensure_defaults()
	return _defaults.get(action, 0)


## 처음 한 번 Input Map의 키를 기본값으로 기억한다.
static func _ensure_defaults() -> void:
	if not _defaults.is_empty():
		return
	for action in ACTIONS:
		_defaults[action] = _first_key(action)


static func _first_key(action: StringName) -> int:
	for event in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.physical_keycode
	return 0


## Input Map에 반영한다: 모든 액션을 (binds 또는 기본) 키로. 패드·마우스 이벤트는 그대로 둔다.
static func apply(binds: Dictionary) -> void:
	_ensure_defaults()
	for action in ACTIONS:
		var code: int = code_of(binds, action)
		if code <= 0 or _first_key(action) == code:
			continue
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = code as Key
		InputMap.action_add_event(action, key)
