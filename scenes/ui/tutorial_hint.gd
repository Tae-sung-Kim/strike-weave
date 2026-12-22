class_name TutorialHint
extends CanvasLayer
# 책임: 첫 판 안내. 화면 아래쪽에 지금 할 행동(이동 → 평타 → 스킬 → 회피)을 한 줄로 보여 주고, 하면 다음으로 넘어간다(TutorialSteps).
# 끝나거나 "건너뛰기"를 누르면 설정 tutorial_done에 기록하고 사라진다. 키 글자는 Input Map에서 읽어 키 설정을 바꿔도 맞다.
# 단계 모드가 아니거나 이미 마쳤으면 나타나지 않는다. 스킬 칸이 비어 있으면 스킬 단계에서 장착 방법을 알려 준다.

@export var panel_top: float = 262.0
@export var panel_width: float = 360.0

var _step: int = 0
var _has_skills: bool = false
var _panel: PanelContainer
var _label: Label
## 마지막에 쓴 입력 장치(true = 패드). 안내 글자의 버튼 이름이 따라간다.
var _pad: bool = false


func _ready() -> void:
	layer = 20
	if SaveManager.get_setting("tutorial_done") or RunManager.mode().stage_spec == null:
		queue_free()
		return
	_panel = PanelContainer.new()
	_panel.position = Vector2((640.0 - panel_width) / 2.0, panel_top)
	_panel.custom_minimum_size = Vector2(panel_width, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var row: HBoxContainer = HBoxContainer.new()
	_panel.add_child(row)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 10)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_label)
	var skip: Button = Button.new()
	skip.text = "TUT_SKIP"
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 9)
	skip.pressed.connect(_finish)
	row.add_child(skip)
	Events.skill_slots_changed.connect(_on_slots)
	Events.input_device_changed.connect(_on_device_changed)
	_show_step()


func _on_slots(skills: Array[SkillData]) -> void:
	_has_skills = false
	for s in skills:
		if s != null:
			_has_skills = true
	_show_step()


func _input(event: InputEvent) -> void:
	if _panel == null or not event.is_pressed() or event.is_echo():
		return
	var action: StringName = &""
	if event.is_action(&"move_to") or Keybinds.DIRECTIONS.any(func(a: StringName) -> bool: return event.is_action(a)):
		action = TutorialSteps.MOVE
	elif event.is_action(&"attack"):
		action = TutorialSteps.ATTACK
	elif event.is_action(&"dodge"):
		action = TutorialSteps.DODGE
	else:
		for skill_action in Player.SKILL_ACTIONS:
			if event.is_action(skill_action):
				action = TutorialSteps.SKILL
	if action == &"":
		return
	var next: int = TutorialSteps.advance(_step, action)
	if next == _step:
		return
	_step = next
	if TutorialSteps.is_done(_step):
		_finish()
	else:
		_show_step()


func _show_step() -> void:
	if _label == null or TutorialSteps.is_done(_step):
		return
	var action: StringName = TutorialSteps.ORDER[_step]
	match action:
		TutorialSteps.MOVE:
			if _pad:
				_label.text = tr("TUT_MOVE_PAD") % [tr("HELP_PAD_LSTICK"), tr("HELP_PAD_RSTICK")]
				return
			var keyboard: bool = Keybinds.code_of(SaveManager.get_setting("keybinds"), &"move_up") != 0
			if keyboard:
				var dirs: PackedStringArray = []
				for dir in [&"move_up", &"move_left", &"move_down", &"move_right"]:
					dirs.append(InputHint.text(dir, false))
				_label.text = tr("TUT_MOVE_KEYS") % "/".join(dirs)
			else:
				_label.text = tr("TUT_MOVE") % InputHint.text(&"move_to", false)
		TutorialSteps.ATTACK:
			_label.text = tr("TUT_ATTACK") % _hint(&"attack")
		TutorialSteps.SKILL:
			var keys: PackedStringArray = []
			for skill_action in Player.SKILL_ACTIONS:
				keys.append(_hint(skill_action))
			_label.text = tr("TUT_SKILL") % "/".join(keys) if _has_skills else tr("TUT_NO_SKILL")
		TutorialSteps.DODGE:
			_label.text = tr("TUT_DODGE") % _hint(&"dodge")


func _hint(action: StringName) -> String:
	return InputHint.text(action, _pad, InputHint.joy_name() if _pad else "")


func _on_device_changed(pad: bool) -> void:
	_pad = pad
	_show_step()


func _finish() -> void:
	SaveManager.set_setting("tutorial_done", true)
	SaveManager.save()
	queue_free()
