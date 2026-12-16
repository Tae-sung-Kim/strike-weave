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
		button.text = tr("KEY_PRESS") if action == _waiting else (OS.get_keycode_string(Keybinds.code_of(binds, action) as Key) if Keybinds.code_of(binds, action) > 0 else InputHint.text(action, false))


func _start_waiting(action: StringName) -> void:
	_waiting = action
	_note.text = tr("KEY_WAITING")
	_refresh()


## 키 하나를 받으면 그 액션에 준다. Esc(pause 액션)는 취소. 키보드 키만 받고 눌린 채 반복되는 입력은 무시한다.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") and _waiting == &"":
		get_viewport().set_input_as_handled()
		close()
		return
	if _waiting == &"":
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		_waiting = &""
		_note.text = tr("KEY_HINT")
		_refresh()
		return
	var code: int = key.physical_keycode
	var binds: Dictionary = _binds()
	var other: StringName = Keybinds.conflict(binds, _waiting, code)
	var taken: bool = other != &"" and Keybinds.code_of(binds, _waiting) <= 0
	if not taken:
		SaveManager.set_setting("keybinds", Keybinds.assign(binds, _waiting, code))
	var other_name: String = tr("KEYACT_" + String(other).to_upper())
	_note.text = tr("KEY_TAKEN") % other_name if taken else (tr("KEY_SWAPPED") % other_name if other != &"" else tr("KEY_HINT"))
	_waiting = &""
	_refresh()


func _on_reset() -> void:
	SaveManager.set_setting("keybinds", {})
	_note.text = tr("KEY_HINT")
	_waiting = &""
	_refresh()
