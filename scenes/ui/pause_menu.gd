extends CanvasLayer
# 책임: Esc로 일시정지를 요청하고, 멈춘 동안 계속하기·다시 하기·메인으로를 보여 준다. 멈출지 말지는 RunManager가 정한다.

@export var pop_time: float = 0.18
@export var pop_from_scale: float = 0.9
## 메뉴·스킬 목록·조작 안내를 합친 덩어리를 화면 가운데에 놓는다(안내 줄 수가 달라져도 가운데 유지).
@export var center_layout: bool = true

var _pop_tween: Tween
## 지금 장착한 스킬(칸 순서, 빈 칸은 null). 일시정지 때 목록으로 보여 준다.
var _skills: Array[SkillData] = []
var _skill_box: VBoxContainer
## 마지막으로 쓴 입력 장치(true = 패드). 조작 안내와 스킬 키 이름이 따라간다.
var _pad: bool = false
## 메뉴 상자들을 한 덩어리로 묶는 노드(통째로 옮겨 가운데에 맞춘다).
var _layout: Control
var _help_box: PanelContainer
var _help_lines: VBoxContainer

@onready var root: Control = $Root
@onready var frame_panel: Control = $Root/Frame
@onready var resume_button: Button = $Root/Buttons/Resume
@onready var retry_button: Button = $Root/Buttons/Retry
@onready var menu_button: Button = $Root/Buttons/Menu
@onready var settings_button: Button = $Root/Buttons/Settings
@onready var settings_menu: SettingsMenu = $SettingsMenu


func _ready() -> void:
	_layout = Control.new()
	_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_layout)
	for node in [$Root/Frame, $Root/Title, $Root/Buttons]:
		node.reparent(_layout, false)
	_add_title_rule(Vector2(150, 131), 140.0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.pause_changed.connect(_on_pause_changed)
	Events.skill_slots_changed.connect(func(skills: Array[SkillData]) -> void: _skills = skills)
	Events.input_device_changed.connect(func(pad: bool) -> void: _pad = pad)
	_build_skill_list()
	_build_help()
	resume_button.pressed.connect(Events.pause_requested.emit)
	retry_button.pressed.connect(Events.run_abandoned.emit.bind(true))
	menu_button.pressed.connect(Events.run_abandoned.emit.bind(false))
	settings_button.pressed.connect(settings_menu.open)
	settings_menu.closed.connect(settings_button.grab_focus)


func _unhandled_input(event: InputEvent) -> void:
	# 설정 창이 열려 있으면 Esc는 설정 창이 닫는다.
	if settings_menu.visible:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Events.pause_requested.emit()


func _on_pause_changed(paused: bool) -> void:
	visible = paused
	if paused:
		_refresh_skill_list()
		_refresh_help()
		_center()
		_pop_in()
		resume_button.grab_focus()


## 패널이 작고 흐리게 시작해 커지며 나타난다(멈춤 중에도 돈다).
func _pop_in() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	root.pivot_offset = root.size / 2.0
	root.scale = Vector2.ONE * pop_from_scale
	root.modulate.a = 0.0
	_pop_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pop_tween.tween_property(root, "scale", Vector2.ONE, pop_time)
	_pop_tween.tween_property(root, "modulate:a", 1.0, pop_time * 0.6)


## 위쪽 메뉴 + 스킬 목록 + 아래 안내 상자를 합친 영역의 가운데가 화면 가운데에 오도록 덩어리를 옮긴다.
func _center() -> void:
	_layout.position = Vector2.ZERO
	if not center_layout:
		return
	var area: Rect2 = Rect2(frame_panel.position, frame_panel.size)
	area = area.merge(Rect2(_skill_box.get_parent().position, _skill_box.get_parent().get_combined_minimum_size()))
	area = area.merge(Rect2(_help_box.position, _help_box.get_combined_minimum_size()))
	_layout.position = root.size / 2.0 - area.get_center()


## 제목 밑 가로 구분선(다른 창과 같은 모양).
func _add_title_rule(at: Vector2, width: float) -> void:
	var rule: HSeparator = SectionBox.divider()
	rule.position = at
	rule.size.x = width
	_layout.add_child(rule)


## 일시정지 메뉴 오른쪽의 "장착 스킬" 목록 뼈대(어두운 막이 마우스를 막아 툴팁을 못 쓰므로 정보를 직접 보여 준다).
func _build_skill_list() -> void:
	var box: PanelContainer = PanelContainer.new()
	box.position = Vector2(310.0, 88.0)
	box.custom_minimum_size = Vector2(190.0, 190.0)
	var style: StyleBoxFlat = SectionBox.box_style(Color(0.1, 0.11, 0.16, 0.9))
	style.set_content_margin_all(8)
	box.add_theme_stylebox_override("panel", style)
	_skill_box = VBoxContainer.new()
	_skill_box.add_theme_constant_override("separation", 3)
	box.add_child(_skill_box)
	_layout.add_child(box)


## 일시정지 메뉴 아래 조작 안내 상자 뼈대. 줄은 _refresh_help()가 마지막으로 쓴 장치(키보드/패드)에 맞춰 채운다.
func _build_help() -> void:
	_help_box = PanelContainer.new()
	_help_box.position = Vector2(110.0, 284.0)
	_help_box.custom_minimum_size = Vector2(420.0, 60.0)
	var style: StyleBoxFlat = SectionBox.box_style(Color(0.1, 0.11, 0.16, 0.9))
	style.set_content_margin_all(6)
	_help_box.add_theme_stylebox_override("panel", style)
	_help_lines = VBoxContainer.new()
	_help_box.add_child(_help_lines)
	_layout.add_child(_help_box)


## 조작 안내 줄을 다시 채운다. 패드면 버튼 이름을 Input Map에서 읽는다(PlayStation 패드면 ×○□△).
func _refresh_help() -> void:
	for child in _help_lines.get_children():
		_help_lines.remove_child(child)
		child.queue_free()
	var lines: Array[String] = []
	if _pad:
		var joy: String = InputHint.joy_name()
		var skills: PackedStringArray = []
		for action in Player.SKILL_ACTIONS:
			skills.append(InputHint.text(action, true, joy))
		lines.append(tr("HELP_PAD_MOVE"))
		lines.append(tr("HELP_PAD_BUTTONS") % [InputHint.text(&"attack", true, joy), InputHint.text(&"dodge", true, joy), " ".join(skills), InputHint.text(&"pause", true, joy)])
		lines.append(tr("HELP_PAD_MENU") % [InputHint.text(&"ui_accept", true, joy), InputHint.text(&"ui_cancel", true, joy)])
	else:
		lines.append(tr("HELP_MOVE"))
		lines.append(tr("HELP_ATTACK"))
		lines.append(tr("HELP_SKILLS"))
	for text in lines:
		var line: Label = Label.new()
		line.text = text
		line.add_theme_font_size_override("font_size", 10)
		_help_lines.add_child(line)


## 칸마다 "키 이름" 줄과 흐린 "태그 · 쿨타임" 줄.
func _refresh_skill_list() -> void:
	for child in _skill_box.get_children():
		_skill_box.remove_child(child)
		child.queue_free()
	var head: Label = Label.new()
	head.text = tr("PAUSE_SKILLS")
	head.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	_skill_box.add_child(head)
	var joy: String = InputHint.joy_name()
	for i in Player.SKILL_ACTIONS.size():
		var skill: SkillData = _skills[i] if i < _skills.size() else null
		var name_label: Label = Label.new()
		name_label.text = "%s  %s" % [InputHint.text(Player.SKILL_ACTIONS[i], _pad, joy), skill.title() if skill != null else tr("PAUSE_EMPTY_SLOT")]
		name_label.add_theme_font_size_override("font_size", 11)
		_skill_box.add_child(name_label)
		if skill != null:
			var info: Label = Label.new()
			info.text = "%s · %s" % [skill.tag_text(" · "), tr("DETAIL_SECONDS") % skill.cooldown]
			info.add_theme_font_size_override("font_size", 9)
			info.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
			_skill_box.add_child(info)
