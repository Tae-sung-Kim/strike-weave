class_name KeybindScreen
extends CanvasLayer
# 책임: 키 설정 창. 액션 행을 누르고 새 키를 누르면 바뀐다(Esc = 취소, 다른 액션이 쓰던 키면 서로 맞바꾼다). 값은 SaveManager 설정의 keybinds(규칙은 Keybinds).
# 설정 창이 자식으로 두고 open()으로 연다. 닫으면 closed. 멈춘 동안에도 동작한다. 창은 코드로 만든다(.tscn은 껍데기만).

signal closed

@export var panel_width: float = 500.0

## 패드 열 색조(키보드·마우스 열과 한눈에 구분).
const PAD_TINT: Color = Color(0.65, 0.85, 1.0)

var _rows: Dictionary = {}
var _pad_rows: Dictionary = {}
var _pad_header: Label
## 입력을 기다리는 중인 행이 패드 열인가.
var _waiting_pad: bool = false
var _waiting: StringName = &""
var _note: Label
var _first: Button
var _preset: OptionButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	hide()
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title: Label = Label.new()
	title.text = "KEY_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var preset_row: HBoxContainer = HBoxContainer.new()
	var preset_label: Label = Label.new()
	preset_label.text = "KEY_PRESET"
	preset_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preset_row.add_child(preset_label)
	_preset = OptionButton.new()
	for key in ["KEY_PRESET_MOUSE", "KEY_PRESET_KEYBOARD", "KEY_PRESET_CUSTOM"]:
		_preset.add_item(key)
	# "직접 설정"은 하나씩 바꾸면 자동으로 표시되는 상태라 직접 고를 수 없다.
	_preset.set_item_disabled(Keybinds.PRESETS.find(Keybinds.PRESET_CUSTOM), true)
	_preset.item_selected.connect(_on_preset_selected)
	Input.joy_connection_changed.connect(func(_id: int, _connected: bool) -> void: _show_pad_column())
	preset_row.add_child(_preset)
	box.add_child(preset_row)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	box.add_child(columns)
	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_header_row())
	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	columns.add_child(right)
	for action in Keybinds.ACTIONS:
		_add_row(right if Keybinds.DIRECTIONS.has(action) else left, action)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 9)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(panel_width - 20.0, 22.0)
	box.add_child(_note)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var reset: Button = Button.new()
	reset.text = "KEY_RESET"
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	var close_button: Button = Button.new()
	close_button.text = "CLOSE"
	close_button.pressed.connect(close)
	buttons.add_child(close_button)
	box.add_child(buttons)


## 열 제목 줄: 키보드·마우스 열과 패드 열(패드 열은 패드가 연결됐을 때만)을 구분한다.
func _header_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var keys: Label = _header_label("KEY_COL_KEYS", 80.0)
	row.add_child(keys)
	_pad_header = _header_label("KEY_COL_PAD", 56.0)
	_pad_header.modulate = PAD_TINT
	row.add_child(_pad_header)
	return row


func _header_label(key: String, width: float) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.custom_minimum_size = Vector2(width, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 9)
	return label


## 패드 버튼 열은 패드가 연결돼 있을 때만 보인다(연결/해제에 따라 바뀐다).
func _show_pad_column() -> void:
	var connected: bool = not Input.get_connected_joypads().is_empty()
	_pad_header.visible = connected
	for action in _pad_rows:
		_pad_rows[action].visible = connected
	if not connected and _waiting_pad:
		_waiting = &""
		_waiting_pad = false
		_refresh()


## 동작 하나의 행(이름 + 현재 입력 버튼)을 parent에 더한다.
func _add_row(parent: Control, action: StringName) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = "KEYACT_" + String(action).to_upper()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(80, 0)
	button.pressed.connect(_start_waiting.bind(action))
	row.add_child(button)
	if Padbinds.ACTIONS.has(action):
		var pad_button: Button = Button.new()
		pad_button.custom_minimum_size = Vector2(56, 0)
		pad_button.modulate = PAD_TINT
		pad_button.pressed.connect(_start_waiting.bind(action, true))
		row.add_child(pad_button)
		_pad_rows[action] = pad_button
	parent.add_child(row)
	_rows[action] = button
	if _first == null:
		_first = button


func open() -> void:
	_waiting = &""
	_waiting_pad = false
	_show_pad_column()
	_note.text = "KEY_HINT"
	_refresh()
	show()
	_first.grab_focus()


func close() -> void:
	if not visible:
		return
	_waiting = &""
	if not SaveManager.save():
		push_warning("키 설정 저장 실패: 다음 실행에 남지 않을 수 있다")
	hide()
	closed.emit()


func _binds() -> Dictionary:
	return SaveManager.get_setting("keybinds")


func _refresh() -> void:
	var binds: Dictionary = _binds()
	_preset.select(Keybinds.PRESETS.find(Keybinds.current_preset(binds)))
	for action in _rows:
		var button: Button = _rows[action]
		button.text = tr("KEY_PRESS") if action == _waiting and not _waiting_pad else _code_text(Keybinds.code_of(binds, action))
	var pad_binds: Dictionary = SaveManager.get_setting("padbinds")
	for action in _pad_rows:
		var pad_button: Button = _pad_rows[action]
		pad_button.text = tr("KEY_PRESS_PAD") if action == _waiting and _waiting_pad else _pad_text(Padbinds.code_of(pad_binds, action))


## 패드 버튼 이름(PlayStation 패드면 ×○□△). 트리거는 L2/R2(Xbox는 LT/RT).
func _pad_text(code: int) -> String:
	var ps: bool = InputHint.is_playstation(InputHint.joy_name())
	if code >= Padbinds.TRIGGER_BASE:
		var left: bool = code == Padbinds.TRIGGER_BASE + JOY_AXIS_TRIGGER_LEFT
		return ("L2" if left else "R2") if ps else ("LT" if left else "RT")
	return (InputHint.PS_BUTTONS if ps else InputHint.XBOX_BUTTONS).get(code, "?")


## 키는 키 이름, 마우스 버튼은 번역된 버튼 이름.
func _code_text(code: int) -> String:
	if code < 0:
		return tr("KEY_MOUSE_%d" % -code)
	return OS.get_keycode_string(code as Key) if code > 0 else tr("KEY_NONE")


func _start_waiting(action: StringName, pad: bool = false) -> void:
	_waiting = action
	_waiting_pad = pad
	_note.text = "KEY_WAITING"
	_refresh()


## 키 또는 마우스 버튼(좌·우클릭·가운데·옆 버튼) 하나를 받으면 그 액션에 준다. Esc(pause 액션)는 취소. 휠·키 반복 입력은 무시한다. 대기 중에 좌클릭하면 좌클릭이 입력된다(이동이 쓰던 입력과 맞바꾼다).
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") and _waiting == &"":
		get_viewport().set_input_as_handled()
		close()
		return
	if _waiting == &"":
		return
	if _waiting_pad:
		_input_pad(event)
		return
	var code: int = 0
	var key: InputEventKey = event as InputEventKey
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if key != null and key.pressed and not key.echo:
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_waiting = &""
			_note.text = "KEY_HINT"
			_refresh()
			return
		code = key.physical_keycode
	elif mouse != null and mouse.pressed and Keybinds.MOUSE_BUTTONS.has(mouse.button_index):
		code = -mouse.button_index
	if code == 0:
		return
	get_viewport().set_input_as_handled()
	var binds: Dictionary = _binds()
	var other: StringName = Keybinds.conflict(binds, _waiting, code)
	var other_name: String = tr("KEYACT_" + String(other).to_upper())
	if other != &"" and Keybinds.code_of(binds, _waiting) == 0:
		_note.text = tr("KEY_TAKEN") % other_name
	else:
		SaveManager.set_setting("keybinds", Keybinds.assign(binds, _waiting, code))
		_note.text = tr("KEY_SWAPPED") % other_name if other != &"" else tr("KEY_HINT")
	_waiting = &""
	_waiting_pad = false
	_refresh()


## 패드 열: 버튼 하나(또는 트리거)를 받으면 그 동작에 준다. Esc·Start(pause)는 취소, 쓸 수 없는 버튼은 무시한다.
func _input_pad(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_waiting = &""
		_note.text = "KEY_HINT"
		_refresh()
		return
	var code: int = Padbinds.code_from_event(event)
	if not Padbinds.is_valid(code):
		return
	get_viewport().set_input_as_handled()
	var pad_binds: Dictionary = SaveManager.get_setting("padbinds")
	var other: StringName = Padbinds.conflict(pad_binds, _waiting, code)
	SaveManager.set_setting("padbinds", Padbinds.assign(pad_binds, _waiting, code))
	_note.text = tr("KEY_SWAPPED") % tr("KEYACT_" + String(other).to_upper()) if other != &"" else tr("KEY_HINT")
	_waiting = &""
	_waiting_pad = false
	_refresh()


## 조작 방식을 고르면 그 프리셋의 키 설정으로 한 번에 바뀐다("직접 설정"은 지금 값을 유지).
func _on_preset_selected(index: int) -> void:
	if Keybinds.PRESETS[index] != Keybinds.PRESET_CUSTOM:
		SaveManager.set_setting("keybinds", Keybinds.preset(Keybinds.PRESETS[index]))
		_note.text = "KEY_HINT"
		_waiting = &""
	_refresh()


func _on_reset() -> void:
	SaveManager.set_setting("keybinds", {})
	SaveManager.set_setting("padbinds", {})
	_waiting_pad = false
	_note.text = "KEY_HINT"
	_waiting = &""
	_refresh()
