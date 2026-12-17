class_name SettingsMenu
extends CanvasLayer
# 책임: 설정 창(흔들림·확대, 히트스톱, 처치 연출, 전체 화면, 음량, 언어). 바꾸면 바로 적용(SaveManager.set_setting), 닫을 때 한 번 저장한다.
# 메인 화면과 일시정지 메뉴가 자식으로 두고 open()으로 연다. 멈춘 동안에도 동작한다. Esc = 닫기.

signal closed

## 설정 창 패널의 가장 좁은 폭.
@export var panel_min_width: float = 180.0

@onready var shake_check: CheckButton = $Root/Panel/Shake
@onready var hitstop_check: CheckButton = $Root/Panel/Hitstop
@onready var kill_fx_check: CheckButton = $Root/Panel/KillFx
@onready var fullscreen_check: CheckButton = $Root/Panel/Fullscreen
@onready var volume_slider: HSlider = $Root/Panel/Volume/Slider
@onready var language_option: OptionButton = $Root/Panel/Language/Option
@onready var controls_button: Button = $Root/Panel/Controls
@onready var colorblind_option: OptionButton = $Root/Panel/Colorblind/Option
@onready var close_button: Button = $Root/Panel/Close

var _keys: KeybindScreen
var _tutorial_button: Button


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
	volume_slider.value_changed.connect(_on_volume_changed)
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
	# 첫 판 안내 다시 보기: 다음 판 시작 때 안내가 다시 나오게 tutorial_done을 끈다.
	_tutorial_button = Button.new()
	_tutorial_button.custom_minimum_size = controls_button.custom_minimum_size
	_tutorial_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tutorial_button.add_theme_font_size_override("font_size", 11)
	_tutorial_button.pressed.connect(_on_tutorial_replay)
	$Root/Panel.add_child(_tutorial_button)
	$Root/Panel.move_child(_tutorial_button, controls_button.get_index() + 1)


func open() -> void:
	# 값을 넣는 동안 바뀜 알림이 다시 저장 경로를 타지 않게 set_*_no_signal.
	shake_check.set_pressed_no_signal(SaveManager.get_setting("shake"))
	hitstop_check.set_pressed_no_signal(SaveManager.get_setting("hitstop"))
	kill_fx_check.set_pressed_no_signal(SaveManager.get_setting("kill_fx"))
	fullscreen_check.set_pressed_no_signal(SaveManager.get_setting("fullscreen"))
	volume_slider.set_value_no_signal(SaveManager.get_setting("volume") * volume_slider.max_value)
	language_option.select(maxi(0, GameSettings.LANGUAGES.find(SaveManager.get_setting("language"))))
	colorblind_option.select(SaveManager.get_setting("colorblind"))
	_tutorial_button.text = "SET_TUTORIAL_REPLAY" if SaveManager.get_setting("tutorial_done") else "SET_TUTORIAL_QUEUED"
	_fit_width()
	show()
	shake_check.grab_focus()


## 패널 폭을 내용(언어마다 글자 길이가 다르다)에 맞춰 가운데에 둔다. 기본 폭 이상.
func _fit_width() -> void:
	var panel: Control = $Root/Panel
	var back: Control = $Root/Back
	var width: float = maxf(panel_min_width, panel.get_combined_minimum_size().x)
	panel.offset_left = 320.0 - width / 2.0
	panel.offset_right = 320.0 + width / 2.0
	back.offset_left = panel.offset_left - 12.0
	back.offset_right = panel.offset_right + 12.0


func _on_tutorial_replay() -> void:
	SaveManager.set_setting("tutorial_done", false)
	_tutorial_button.text = "SET_TUTORIAL_QUEUED"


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


func _on_volume_changed(value: float) -> void:
	SaveManager.set_setting("volume", value / volume_slider.max_value)


func _on_language_selected(index: int) -> void:
	SaveManager.set_setting("language", GameSettings.LANGUAGES[index])


func _on_colorblind_selected(index: int) -> void:
	SaveManager.set_setting("colorblind", index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fit_width.call_deferred()
		# 글자가 바뀐 뒤 최소 폭이 다시 계산되는 다음 프레임에도 한 번 더 맞춘다.
		if not get_tree().process_frame.is_connected(_fit_width):
			get_tree().process_frame.connect(_fit_width, CONNECT_ONE_SHOT)
