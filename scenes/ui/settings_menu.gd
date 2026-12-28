class_name SettingsMenu
extends CanvasLayer
# 책임: 설정 창(흔들림·확대, 히트스톱, 처치 연출, 전체 화면, 음량, 언어). 바꾸면 바로 적용(SaveManager.set_setting), 닫을 때 한 번 저장한다.
# 메인 화면과 일시정지 메뉴가 자식으로 두고 open()으로 연다. 멈춘 동안에도 동작한다. Esc = 닫기.

signal closed

## 설정 창 패널의 가장 좁은 폭.
@export var panel_min_width: float = 330.0
## 틀이 내용 바깥으로 나오는 폭(px).
@export var back_pad: float = 12.0
## 아래 단추 폭(px).
@export var button_width: float = 110.0
## 언어·색약 고르는 칸 폭(px).
@export var option_width: float = 182.0

@onready var shake_check: CheckButton = $Root/Panel/Shake
@onready var hitstop_check: CheckButton = $Root/Panel/Hitstop
@onready var kill_fx_check: CheckButton = $Root/Panel/KillFx
@onready var fullscreen_check: CheckButton = $Root/Panel/Fullscreen
@onready var language_option: OptionButton = $Root/Panel/Language/Option
@onready var controls_button: Button = $Root/Panel/Controls
@onready var colorblind_option: OptionButton = $Root/Panel/Colorblind/Option
@onready var close_button: Button = $Root/Panel/Close

var _keys: KeybindScreen
var _tutorial_button: CheckButton
var _numbers_button: CheckButton
var _dodge_button: CheckButton
var _less_fx_button: CheckButton
## 소리 줄마다 [이름 키, 음량 설정, 켜기 설정]. "muted"만 뜻이 반대다(켜짐 = 소리 남).
const SOUNDS: Array[Array] = [["SET_VOLUME", "volume", "muted"], ["SET_MUSIC", "music_volume", "music_on"], ["SET_SFX", "sfx_volume", "sfx_on"]]
## SOUNDS와 같은 순서의 줄, 음량 막대, 숫자(0~100%), 켜기.
var _sound_rows: Array[HBoxContainer] = []
var _sliders: Array[HSlider] = []
var _percents: Array[Label] = []
var _sound_checks: Array[CheckButton] = []
## 탭 버튼과 탭마다 보일 카드(같은 순서).
var _tabs: Array[Button] = []
var _tab_cards: Array[Control] = []


func _ready() -> void:
	var rule: HSeparator = SectionBox.divider()
	$Root/Panel.add_child(rule)
	$Root/Panel.move_child(rule, 1)
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	shake_check.toggled.connect(_on_toggled.bind("shake"))
	hitstop_check.toggled.connect(_on_toggled.bind("hitstop"))
	kill_fx_check.toggled.connect(_on_toggled.bind("kill_fx"))
	fullscreen_check.toggled.connect(_on_toggled.bind("fullscreen"))
	_build_sound_rows()
	# 항목 글자는 번역 키(LANG_AUTO 등), 순서는 GameSettings.LANGUAGES와 같다.
	for code in GameSettings.LANGUAGES:
		language_option.add_item("LANG_" + (code.to_upper() if code != "" else "AUTO"))
	language_option.item_selected.connect(_on_language_selected)
	for key in ["SET_CB_OFF", "SET_CB_PROTAN", "SET_CB_DEUTAN", "SET_CB_TRITAN"]:
		colorblind_option.add_item(key)
	colorblind_option.item_selected.connect(_on_colorblind_selected)
	close_button.pressed.connect(close)
	_keys = (load("res://scenes/ui/keybind_screen.tscn") as PackedScene).instantiate()
	add_child(_keys)
	_keys.closed.connect(controls_button.grab_focus)
	controls_button.pressed.connect(_keys.open)
	# 대미지 숫자 표시: 끄면 일반 숫자를 안 띄운다(콤보 배율·반응 이름은 남는다). 적이 많을 때 화면 정리·부하 줄이기.
	_numbers_button = _check("SET_DAMAGE_NUMBERS", _on_toggled.bind("damage_numbers"))
	# 완벽 회피 연출(슬로모·확대): 끄면 글자만 남는다.
	_dodge_button = _check("SET_DODGE_FX", _on_toggled.bind("dodge_fx"))
	# 스킬 연출 줄이기: 바닥 자국과 콤보로 커지는 연출만 끈다(속성 모양은 남는다).
	_less_fx_button = _check("SET_LESS_SKILL_FX", _on_toggled.bind("less_skill_fx"))
	# 첫 판 안내 다시 보기: 켜면 다음 판에 안내가 나오고(tutorial_done 꺼짐), 끄면 안 나온다.
	_tutorial_button = _check("SET_TUTORIAL_REPLAY", _on_tutorial_toggled)
	_decorate()


func _check(key: String, handler: Callable) -> CheckButton:
	var button: CheckButton = CheckButton.new()
	button.text = key
	button.add_theme_font_size_override("font_size", 11)
	button.toggled.connect(handler)
	$Root/Panel.add_child(button)
	return button


func open() -> void:
	# 값을 넣는 동안 바뀜 알림이 다시 저장 경로를 타지 않게 set_*_no_signal.
	shake_check.set_pressed_no_signal(SaveManager.get_setting("shake"))
	hitstop_check.set_pressed_no_signal(SaveManager.get_setting("hitstop"))
	kill_fx_check.set_pressed_no_signal(SaveManager.get_setting("kill_fx"))
	_numbers_button.set_pressed_no_signal(SaveManager.get_setting("damage_numbers"))
	_dodge_button.set_pressed_no_signal(SaveManager.get_setting("dodge_fx"))
	_less_fx_button.set_pressed_no_signal(SaveManager.get_setting("less_skill_fx"))
	fullscreen_check.set_pressed_no_signal(SaveManager.get_setting("fullscreen"))
	for i in SOUNDS.size():
		_sliders[i].set_value_no_signal(SaveManager.get_setting(SOUNDS[i][1]) * _sliders[i].max_value)
		_show_percent(i)
		_sound_checks[i].set_pressed_no_signal(SaveManager.get_setting(SOUNDS[i][2]) != (SOUNDS[i][2] == "muted"))
	language_option.select(maxi(0, GameSettings.LANGUAGES.find(SaveManager.get_setting("language"))))
	colorblind_option.select(SaveManager.get_setting("colorblind"))
	_tutorial_button.set_pressed_no_signal(not SaveManager.get_setting("tutorial_done"))
	_show_tab(0)
	show()
	shake_check.grab_focus()


## 탭 하나의 카드만 보이고 창 크기를 다시 맞춘다.
func _show_tab(index: int) -> void:
	for i in _tab_cards.size():
		_tabs[i].set_pressed_no_signal(i == index)
		_tab_cards[i].visible = i == index
	_refit()


## 패널 크기를 내용(언어마다 글자 길이가 다르다)에 맞춰 화면 가운데에 둔다. 기본 폭 이상.
func _fit_width() -> void:
	var panel: Control = $Root/Panel
	var back: Control = $Root/Back
	# 탭을 바꿔도 창 크기가 그대로이게 두 카드를 가장 큰 쪽에 맞춘다(숨은 카드는 크기 계산에서 빠진다).
	var card_size: Vector2 = Vector2.ZERO
	for card in _tab_cards:
		card.custom_minimum_size = Vector2.ZERO
		card_size = card_size.max(card.get_combined_minimum_size())
	for card in _tab_cards:
		card.custom_minimum_size = card_size
	var size: Vector2 = panel.get_combined_minimum_size()
	var width: float = maxf(panel_min_width, size.x)
	panel.offset_left = 320.0 - width / 2.0
	panel.offset_right = 320.0 + width / 2.0
	panel.offset_top = 180.0 - size.y / 2.0
	panel.offset_bottom = 180.0 + size.y / 2.0
	back.offset_left = panel.offset_left - back_pad
	back.offset_right = panel.offset_right + back_pad
	back.offset_top = panel.offset_top - back_pad
	back.offset_bottom = panel.offset_bottom + back_pad


## 꾸미기(.tscn은 그대로): 둥근 테두리 틀, 탭(연출 / 일반)마다 카드 하나, 조작 설정·닫기를 한 줄로.
func _decorate() -> void:
	var back: ColorRect = $Root/Back
	var panel: VBoxContainer = $Root/Panel
	back.color = Color(0, 0, 0, 0)
	var frame: Panel = Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _card_style(Color(0.075, 0.075, 0.11), Color(0.55, 0.45, 0.28), 2, 8, 0))
	back.add_child(frame)
	# 탭 두 개: 연출(화면 흔들림·멈춤·슬로모·숫자) / 일반(화면 / 소리 / 언어·접근성). 항목이 늘어도 창이 화면을 넘지 않게.
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 4)
	panel.add_child(tabs)
	panel.move_child(tabs, 2)
	var effects: VBoxContainer = _card(panel, 3)
	for check in [shake_check, hitstop_check, kill_fx_check, _dodge_button, _less_fx_button, _numbers_button]:
		check.reparent(effects)
	var general: VBoxContainer = _card(panel, 4)
	general.add_theme_constant_override("separation", 3)
	_group(general, "SET_GROUP_SCREEN", [fullscreen_check])
	_group(general, "SET_GROUP_SOUND", _sound_rows)
	_group(general, "SET_GROUP_ACCESS", [$Root/Panel/Language, $Root/Panel/Colorblind, _tutorial_button])
	# 이름은 왼쪽, 입력 칸은 오른쪽 끝에 맞춘다.
	for option: OptionButton in [language_option, colorblind_option]:
		option.size_flags_horizontal = Control.SIZE_SHRINK_END
		option.custom_minimum_size.x = option_width
		option.get_node("../Label").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var group: ButtonGroup = ButtonGroup.new()
	for i in 2:
		var tab: Button = Button.new()
		tab.text = ["SET_TAB_EFFECTS", "SET_TAB_GENERAL"][i]
		tab.toggle_mode = true
		tab.button_group = group
		tab.custom_minimum_size = Vector2(button_width, 22.0)
		tab.pressed.connect(_show_tab.bind(i))
		tabs.add_child(tab)
		_tabs.append(tab)
	ListTabs.style_buttons(_tabs, 11)
	_tab_cards = [effects.get_parent(), general.get_parent()]
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	panel.add_child(buttons)
	panel.move_child(buttons, 5)
	controls_button.reparent(buttons)
	close_button.reparent(buttons)
	controls_button.custom_minimum_size = Vector2(button_width, 24.0)
	close_button.custom_minimum_size = Vector2(button_width, 24.0)


## 작은 제목과 가로줄을 넣고 그 아래로 줄들을 옮긴다.
func _group(box: VBoxContainer, key: String, rows: Array) -> void:
	var head: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = key
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	head.add_child(label)
	var rule: HSeparator = SectionBox.divider()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(rule)
	box.add_child(head)
	for row: Control in rows:
		row.reparent(box)


## 둥근 카드 안에 세로 상자를 만들어 panel의 index 자리에 끼운다. 안쪽 상자를 돌려준다.
func _card(panel: VBoxContainer, index: int) -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style(Color(0.115, 0.115, 0.16), Color(0.3, 0.28, 0.38), 1, 5, 5))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	panel.add_child(card)
	panel.move_child(card, index)
	return box


func _card_style(fill: Color, border: Color, border_width: int, radius: int, margin: float) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style


func _on_tutorial_toggled(on: bool) -> void:
	SaveManager.set_setting("tutorial_done", not on)


func close() -> void:
	if not visible:
		return
	if not SaveManager.save():
		push_warning("설정 저장 실패: 다음 실행에 남지 않을 수 있다")
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _keys.visible:
		return
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _on_toggled(value: bool, key: String) -> void:
	SaveManager.set_setting(key, value)


func _on_sound_changed(value: float, index: int) -> void:
	SaveManager.set_setting(SOUNDS[index][1], value / _sliders[index].max_value)
	_show_percent(index)


func _on_sound_toggled(on: bool, key: String) -> void:
	SaveManager.set_setting(key, on != (key == "muted"))


func _show_percent(index: int) -> void:
	_percents[index].text = "%d%%" % roundi(_sliders[index].value / _sliders[index].max_value * 100.0)


## 씬의 음량 줄을 본떠 소리마다 이름 · 막대 · 숫자 · 켜기 한 줄을 만든다.
func _build_sound_rows() -> void:
	var first: HBoxContainer = $Root/Panel/Volume
	for i in SOUNDS.size():
		_sound_rows.append(first if i == 0 else first.duplicate(0) as HBoxContainer)
	for i in SOUNDS.size():
		var row: HBoxContainer = _sound_rows[i]
		if i > 0:
			$Root/Panel.add_child(row)
		var label: Label = row.get_node("Label")
		label.text = SOUNDS[i][0]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var slider: HSlider = row.get_node("Slider")
		slider.size_flags_horizontal = Control.SIZE_SHRINK_END
		slider.value_changed.connect(_on_sound_changed.bind(i))
		_sliders.append(slider)
		var percent: Label = Label.new()
		percent.add_theme_font_size_override("font_size", 11)
		percent.custom_minimum_size.x = 34.0
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(percent)
		_percents.append(percent)
		var button: CheckButton = CheckButton.new()
		button.toggled.connect(_on_sound_toggled.bind(SOUNDS[i][2]))
		row.add_child(button)
		# 패드: 스위치에서 왼쪽 = 같은 줄의 막대(막대에서는 좌우가 값 조절이라 위아래로 나간다).
		button.focus_neighbor_left = button.get_path_to(slider)
		_sound_checks.append(button)


func _on_language_selected(index: int) -> void:
	SaveManager.set_setting("language", GameSettings.LANGUAGES[index])


func _on_colorblind_selected(index: int) -> void:
	SaveManager.set_setting("colorblind", index)


## 지금 한 번, 그리고 글자 최소 폭이 다시 계산된 다음 프레임에 한 번 더 크기를 맞춘다.
func _refit() -> void:
	_fit_width()
	if not get_tree().process_frame.is_connected(_fit_width):
		get_tree().process_frame.connect(_fit_width, CONNECT_ONE_SHOT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refit()
