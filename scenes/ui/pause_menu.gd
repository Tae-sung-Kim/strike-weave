extends CanvasLayer
# 책임: Esc로 일시정지를 요청하고, 멈춘 동안 계속하기·다시 하기·메인으로를 보여 준다. 멈출지 말지는 RunManager가 정한다.

@onready var resume_button: Button = $Root/Buttons/Resume
@onready var retry_button: Button = $Root/Buttons/Retry
@onready var menu_button: Button = $Root/Buttons/Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.pause_changed.connect(_on_pause_changed)
	resume_button.pressed.connect(Events.pause_requested.emit)
	retry_button.pressed.connect(Events.run_abandoned.emit.bind(true))
	menu_button.pressed.connect(Events.run_abandoned.emit.bind(false))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Events.pause_requested.emit()


func _on_pause_changed(paused: bool) -> void:
	visible = paused
	if paused:
		resume_button.grab_focus()
