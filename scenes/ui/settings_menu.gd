class_name SettingsMenu
extends CanvasLayer
# 책임: 설정 창(흔들림·히트스톱·전체 화면·음량). 바꾸면 바로 적용(SaveManager.set_setting), 닫을 때 한 번 저장한다.
# 메인 화면과 일시정지 메뉴가 자식으로 두고 open()으로 연다. 멈춘 동안에도 동작한다. Esc = 닫기.

signal closed

@onready var shake_check: CheckButton = $Root/Panel/Shake
@onready var hitstop_check: CheckButton = $Root/Panel/Hitstop
@onready var fullscreen_check: CheckButton = $Root/Panel/Fullscreen
@onready var volume_slider: HSlider = $Root/Panel/Volume/Slider
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	shake_check.toggled.connect(_on_toggled.bind("shake"))
	hitstop_check.toggled.connect(_on_toggled.bind("hitstop"))
	fullscreen_check.toggled.connect(_on_toggled.bind("fullscreen"))
	volume_slider.value_changed.connect(_on_volume_changed)
	close_button.pressed.connect(close)


func open() -> void:
	# 값을 넣는 동안 바뀜 알림이 다시 저장 경로를 타지 않게 set_*_no_signal.
	shake_check.set_pressed_no_signal(SaveManager.get_setting("shake"))
	hitstop_check.set_pressed_no_signal(SaveManager.get_setting("hitstop"))
	fullscreen_check.set_pressed_no_signal(SaveManager.get_setting("fullscreen"))
	volume_slider.set_value_no_signal(SaveManager.get_setting("volume") * volume_slider.max_value)
	show()
	shake_check.grab_focus()


func close() -> void:
	if not visible:
		return
	if not SaveManager.save():
		push_warning("설정 저장 실패: 다음 실행에 남지 않을 수 있다")
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _on_toggled(value: bool, key: String) -> void:
	SaveManager.set_setting(key, value)


func _on_volume_changed(value: float) -> void:
	SaveManager.set_setting("volume", value / volume_slider.max_value)
