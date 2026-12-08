extends CanvasLayer
# 책임: Esc로 일시정지를 요청하고, 멈춘 동안 계속하기·다시 하기·메인으로를 보여 준다. 멈출지 말지는 RunManager가 정한다.

@export var pop_time: float = 0.18
@export var pop_from_scale: float = 0.9

var _pop_tween: Tween

@onready var root: Control = $Root
@onready var resume_button: Button = $Root/Buttons/Resume
@onready var retry_button: Button = $Root/Buttons/Retry
@onready var menu_button: Button = $Root/Buttons/Menu
@onready var settings_button: Button = $Root/Buttons/Settings
@onready var settings_menu: SettingsMenu = $SettingsMenu


func _ready() -> void:
	_add_title_rule(Vector2(250, 131), 140.0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.pause_changed.connect(_on_pause_changed)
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
