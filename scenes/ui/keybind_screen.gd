class_name KeybindScreen
extends CanvasLayer
# 책임: 키 설정 창. 액션 행을 누르고 새 키를 누르면 바뀐다(Esc = 취소, 다른 액션이 쓰던 키면 서로 맞바꾼다). 값은 SaveManager 설정의 keybinds(규칙은 Keybinds).
# 설정 창이 자식으로 두고 open()으로 연다. 닫으면 closed. 멈춘 동안에도 동작한다. 창은 코드로 만든다(.tscn은 껍데기만).

signal closed

@export var panel_width: float = 230.0

var _rows: Dictionary = {}
var _waiting: StringName = &""
var _note: Label
var _first: Button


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
	title.text = tr("KEY_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for action in Keybinds.ACTIONS:
		var row: HBoxContainer = HBoxContainer.new()
		var label: Label = Label.new()
		label.text = tr("KEYACT_" + String(action).to_upper())
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(80, 0)
		button.pressed.connect(_start_waiting.bind(action))
		row.add_child(button)
		box.add_child(row)
		_rows[action] = button
		if _first == null:
			_first = button
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 9)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(panel_width - 20.0, 22.0)
	box.add_child(_note)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var reset: Button = Button.new()
	reset.text = tr("KEY_RESET")
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE")
	close_button.pressed.connect(close)
	buttons.add_child(close_button)
	box.add_child(buttons)


func open() -> void:
	_waiting = &""
	_note.text = tr("KEY_HINT")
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
	for action in _rows:
		var button: Button = _rows[action]
		button.text = tr("KEY_PRESS") if action == _waiting else _code_text(Keybinds.code_of(binds, action))


## 키는 키 이름, 마우스 버튼은 번역된 버튼 이름.
func _code_text(code: int) -> String:
	if code < 0:
		return tr("KEY_MOUSE_%d" % -code)
	return OS.get_keycode_string(code as Key) if code > 0 else "?"


func _start_waiting(action: StringName) -> void:
	_waiting = action
	_note.text = tr("KEY_WAITING")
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
	var code: int = 0
	var key: InputEventKey = event as InputEventKey
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if key != null and key.pressed and not key.echo:
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_waiting = &""
			_note.text = tr("KEY_HINT")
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
	SaveManager.set_setting("keybinds", Keybinds.assign(binds, _waiting, code))
	_note.text = tr("KEY_SWAPPED") % tr("KEYACT_" + String(other).to_upper()) if other != &"" else tr("KEY_HINT")
	_waiting = &""
	_refresh()


func _on_reset() -> void:
	SaveManager.set_setting("keybinds", {})
	_note.text = tr("KEY_HINT")
	_waiting = &""
	_refresh()
