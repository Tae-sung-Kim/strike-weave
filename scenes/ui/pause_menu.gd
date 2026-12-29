extends CanvasLayer
# 책임: Esc로 일시정지를 요청하고, 멈춘 동안 계속하기·다시 하기·메인으로를 보여 준다. 멈출지 말지는 RunManager가 정한다.

@export var pop_time: float = 0.18
@export var pop_from_scale: float = 0.9
## 메뉴·스킬 목록·조작 안내를 합친 덩어리를 화면 가운데에 놓는다(안내 줄 수가 달라져도 가운데 유지).
@export var center_layout: bool = true
@export var warn_color: Color = Color(0.95, 0.68, 0.45)
@export var warn_bg: Color = Color(0.95, 0.5, 0.3, 0.1)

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
var _warn_box: PanelContainer
var _warn_label: Label
## 지금 단계에서 아직 받지 않은 재화·아이템 수. 그만두면 잃는다는 안내에 쓴다.
var _at_risk_gold: int = 0
var _at_risk_items: int = 0
## 진행 중인 의뢰 줄과 취소 버튼(의뢰가 없거나 이미 깼으면 숨긴다).
var _quest_row: HBoxContainer
var _quest_label: Label
var _quest_cancel: Button
var _confirm: ConfirmDialog = ConfirmDialog.new()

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
	Events.reward_changed.connect(func(amount: int) -> void: _at_risk_gold = amount)
	Events.bag_changed.connect(func(items: Array) -> void: _at_risk_items = items.size())
	_build_skill_list()
	_build_help()
	root.add_child(_confirm)
	_confirm.visibility_changed.connect(_on_confirm_visibility)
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
	_confirm.hide()
	if paused:
		_refresh_skill_list()
		_refresh_quest()
		_refresh_help()
		_center()
		_pop_in()
		resume_button.grab_focus()


## 패널이 작고 흐리게 시작해 커지며 나타난다(멈춤 중에도 돈다).
func _pop_in() -> void:
	_pop_tween = UiPop.play(self, root, _pop_tween, pop_from_scale, pop_time)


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
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_help_box.add_child(column)
	_help_lines = VBoxContainer.new()
	column.add_child(_help_lines)
	column.add_child(_build_quest_row())
	column.add_child(_build_warning())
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
			skills.append(_key(InputHint.text(action, true, joy)))
		# 키보드와 같은 세 줄(이동·회피 / 평타·조준 / 스킬), 버튼 이름은 같은 금색.
		lines.append(tr("HELP_KEY_MOVE") % [_key(tr("HELP_PAD_LSTICK")), _key(InputHint.text(&"dodge", true, joy))])
		lines.append(tr("HELP_PAD_ATTACK") % [_key(InputHint.text(&"attack", true, joy)), _key(tr("HELP_PAD_RSTICK"))])
		lines.append(tr("HELP_KEY_SKILLS") % " / ".join(skills))
	else:
		var skill_keys: PackedStringArray = []
		for action in Player.SKILL_ACTIONS:
			skill_keys.append(_key(InputHint.text(action, false)))
		lines.append(tr("HELP_KEY_MOVE") % [_move_keys(), _key(InputHint.text(&"dodge", false))])
		lines.append(tr("HELP_KEY_ATTACK") % _key(InputHint.text(&"attack", false)))
		lines.append(tr("HELP_KEY_SKILLS") % " / ".join(skill_keys))
	var warning: String = quit_warning(_at_risk_gold, _at_risk_items, tr("PAUSE_QUIT_LOSES"), tr("PAUSE_QUIT_GOLD"), tr("PAUSE_QUIT_ITEMS"))
	_warn_label.text = warning
	# 무한 모드는 나가도 번 것을 모두 받으므로 잃는다는 경고가 없다.
	_warn_box.visible = warning != "" and not RunManager.mode().endless
	for text in lines:
		var line: RichTextLabel = RichTextLabel.new()
		line.bbcode_enabled = true
		line.fit_content = true
		line.scroll_active = false
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.add_theme_font_size_override("normal_font_size", 10)
		line.text = text
		_help_lines.add_child(line)


## 의뢰 진행과 취소 버튼 한 줄.
func _build_quest_row() -> HBoxContainer:
	_quest_row = HBoxContainer.new()
	_quest_label = Label.new()
	_quest_label.add_theme_font_size_override("font_size", 10)
	_quest_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_quest_row.add_child(_quest_label)
	_quest_cancel = Button.new()
	_quest_cancel.text = "QUEST_CANCEL"
	_quest_cancel.add_theme_font_size_override("font_size", 10)
	_quest_cancel.pressed.connect(_ask_cancel)
	_quest_row.add_child(_quest_cancel)
	return _quest_row


func _refresh_quest() -> void:
	var quests: RunQuests = RunManager.quests
	_quest_row.visible = quests.quest != null and not quests.done
	if _quest_row.visible:
		_quest_label.text = tr("HUD_QUEST") % [RunQuests.label_of(quests.quest, quests.from_stage), quests.count, quests.quest.target]


func _ask_cancel() -> void:
	_confirm.open("QUEST_CANCEL_ASK", [tr("QUEST_CANCEL_NOTE")], [], tr("QUEST_CANCEL"), func() -> void:
		RunManager.quests.cancel()
		_refresh_quest()
		_center.call_deferred())


## 확인 창이 닫히면 포커스를 돌려준다(취소했으면 버튼이 없으니 계속하기로).
func _on_confirm_visibility() -> void:
	if not _confirm.visible and visible:
		(_quest_cancel if _quest_row.visible else resume_button).grab_focus.call_deferred()

## 그만두면 잃는 것 안내 칸: 조작 안내 아래, 왼쪽에 주황 띠가 있는 옅은 칸.
func _build_warning() -> PanelContainer:
	_warn_box = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = warn_bg
	style.border_color = warn_color
	style.border_width_left = 3
	style.set_corner_radius_all(3)
	style.content_margin_left = 8
	style.content_margin_right = 6
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	_warn_box.add_theme_stylebox_override("panel", style)
	_warn_label = Label.new()
	_warn_label.add_theme_font_size_override("font_size", 9)
	_warn_label.add_theme_color_override("font_color", warn_color)
	_warn_box.add_child(_warn_label)
	_warn_box.hide()
	return _warn_box


## 그만두면 잃는 것 안내(순수 계산). 잃을 게 없으면 빈 글자.
static func quit_warning(gold: int, items: int, line_format: String, gold_format: String, items_format: String) -> String:
	if gold <= 0 and items <= 0:
		return ""
	var parts: PackedStringArray = []
	if gold > 0:
		parts.append(gold_format % ("+" + NumberFormat.group(gold)))
	if items > 0:
		parts.append(items_format % items)
	return line_format % " · ".join(parts)


## 키 이름을 금색으로 강조하는 글자(BBCode).
func _key(name: String) -> String:
	return "[color=#ffd987]%s[/color]" % name


## 이동 안내용 키: 방향 키를 설정했으면 위·왼쪽·아래·오른쪽 키, 아니면 클릭 이동 입력.
func _move_keys() -> String:
	if Keybinds.code_of(SaveManager.get_setting("keybinds"), &"move_up") != 0:
		var dirs: PackedStringArray = []
		for action in [&"move_up", &"move_left", &"move_down", &"move_right"]:
			dirs.append(InputHint.text(action, false))
		return _key("/".join(dirs))
	return _key(InputHint.text(&"move_to", false))


## 칸마다 키 이름 칩, 속성 색 막대, 이름, 흐린 "태그 · 쿨타임" 줄.
func _refresh_skill_list() -> void:
	for child in _skill_box.get_children():
		_skill_box.remove_child(child)
		child.queue_free()
	var head: Label = Label.new()
	head.text = "PAUSE_SKILLS"
	head.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	_skill_box.add_child(head)
	_skill_box.add_child(HSeparator.new())
	var joy: String = InputHint.joy_name()
	for i in Player.SKILL_ACTIONS.size():
		var skill: SkillData = _skills[i] if i < _skills.size() else null
		_skill_box.add_child(_skill_row(InputHint.text(Player.SKILL_ACTIONS[i], _pad, joy), skill))


## 칸 하나: 키 이름 + 속성 색 막대 + 이름 + 흐린 정보 줄. 빈 칸은 흐리게.
func _skill_row(key_name: String, skill: SkillData) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var key: Label = Label.new()
	key.text = key_name
	key.custom_minimum_size = Vector2(26, 0)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	row.add_child(key)
	var bar: ColorRect = ColorRect.new()
	bar.custom_minimum_size = Vector2(3, 0)
	bar.color = skill.color() if skill != null else Color(0.3, 0.3, 0.38)
	row.add_child(bar)
	var text: VBoxContainer = VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	var name_label: Label = Label.new()
	name_label.text = skill.title() if skill != null else tr("PAUSE_EMPTY_SLOT")
	name_label.add_theme_font_size_override("font_size", 11)
	if skill == null:
		name_label.modulate = Color(1, 1, 1, 0.45)
	text.add_child(name_label)
	if skill != null:
		var info: Label = Label.new()
		info.text = "%s · %s" % [skill.tag_text(" · "), tr("DETAIL_SECONDS") % skill.cooldown]
		info.add_theme_font_size_override("font_size", 9)
		info.add_theme_color_override("font_color", Color(0.6, 0.62, 0.7))
		text.add_child(info)
	row.add_child(text)
	return row
