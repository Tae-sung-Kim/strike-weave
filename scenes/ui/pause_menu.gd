extends CanvasLayer
# 책임: Esc로 일시정지를 요청하고, 멈춘 동안 계속하기·다시 하기·메인으로를 보여 준다. 멈출지 말지는 RunManager가 정한다.

@export var pop_time: float = 0.18
@export var pop_from_scale: float = 0.9

var _pop_tween: Tween
## 지금 장착한 스킬(칸 순서, 빈 칸은 null). 일시정지 때 목록으로 보여 준다.
var _skills: Array[SkillData] = []
var _skill_box: VBoxContainer

## 스킬 칸 키 글자(Player.SKILL_ACTIONS 순서).
const KEY_LETTERS: Array[String] = ["Q", "W", "E", "R", "F"]

@onready var root: Control = $Root
@onready var resume_button: Button = $Root/Buttons/Resume
@onready var retry_button: Button = $Root/Buttons/Retry
@onready var menu_button: Button = $Root/Buttons/Menu
@onready var settings_button: Button = $Root/Buttons/Settings
@onready var settings_menu: SettingsMenu = $SettingsMenu


func _ready() -> void:
	_add_title_rule(Vector2(150, 131), 140.0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.pause_changed.connect(_on_pause_changed)
	Events.skill_slots_changed.connect(func(skills: Array[SkillData]) -> void: _skills = skills)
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


## 제목 밑 가로 구분선(다른 창과 같은 모양).
func _add_title_rule(at: Vector2, width: float) -> void:
	var rule: HSeparator = SectionBox.divider()
	rule.position = at
	rule.size.x = width
	$Root.add_child(rule)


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
	$Root.add_child(box)


## 일시정지 메뉴 아래 조작 안내(키 이름이 글자에 들어 있다. 키 바꾸기 화면이 생기면 Input Map에서 읽도록 바꿀 것).
func _build_help() -> void:
	var box: PanelContainer = PanelContainer.new()
	box.position = Vector2(110.0, 284.0)
	box.custom_minimum_size = Vector2(420.0, 60.0)
	var style: StyleBoxFlat = SectionBox.box_style(Color(0.1, 0.11, 0.16, 0.9))
	style.set_content_margin_all(6)
	box.add_theme_stylebox_override("panel", style)
	var lines: VBoxContainer = VBoxContainer.new()
	for key in ["HELP_MOVE", "HELP_ATTACK", "HELP_SKILLS", "HELP_PAD"]:
		var line: Label = Label.new()
		line.text = tr(key)
		line.add_theme_font_size_override("font_size", 10)
		lines.add_child(line)
	box.add_child(lines)
	$Root.add_child(box)


## 칸마다 "키 이름" 줄과 흐린 "태그 · 쿨타임" 줄.
func _refresh_skill_list() -> void:
	for child in _skill_box.get_children():
		_skill_box.remove_child(child)
		child.queue_free()
	var head: Label = Label.new()
	head.text = tr("PAUSE_SKILLS")
	head.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	_skill_box.add_child(head)
	for i in KEY_LETTERS.size():
		var skill: SkillData = _skills[i] if i < _skills.size() else null
		var name_label: Label = Label.new()
		name_label.text = "%s  %s" % [KEY_LETTERS[i], skill.title() if skill != null else tr("PAUSE_EMPTY_SLOT")]
		name_label.add_theme_font_size_override("font_size", 11)
		_skill_box.add_child(name_label)
		if skill != null:
			var info: Label = Label.new()
			info.text = "%s · %s" % [skill.tag_text(" · "), tr("DETAIL_SECONDS") % skill.cooldown]
			info.add_theme_font_size_override("font_size", 9)
			info.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
			_skill_box.add_child(info)
