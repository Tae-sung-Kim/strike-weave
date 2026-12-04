extends CanvasLayer
# 책임: 판 결과(승패, 웨이브, 처치, 레벨, 재화)를 보여 주고 다시 하기·메인으로를 알린다. 멈춘 동안 동작한다.

@export var victory_text: String = "승리!"
@export var defeat_text: String = "패배"
@export var victory_color: Color = Color(1.0, 0.85, 0.3)
@export var defeat_color: Color = Color(1.0, 0.4, 0.4)
## 순서: 웨이브, 전체 웨이브, 처치, 레벨, 얻은 재화, 보유 재화.
@export_multiline var body_format: String = "웨이브 %d / %d\n처치 %d\n레벨 %d\n\n재화 +%d (보유 %d)"

@onready var title: Label = $Root/Title
@onready var body: Label = $Root/Body
@onready var retry_button: Button = $Root/Buttons/Retry
@onready var menu_button: Button = $Root/Buttons/Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.run_result_ready.connect(_on_run_result_ready)
	retry_button.pressed.connect(Events.retry_requested.emit)
	menu_button.pressed.connect(Events.main_menu_requested.emit)


func _on_run_result_ready(result: Dictionary) -> void:
	var victory: bool = result["victory"]
	title.text = victory_text if victory else defeat_text
	title.add_theme_color_override("font_color", victory_color if victory else defeat_color)
	body.text = body_format % [result["wave"], result["total_waves"], result["kills"], result["level"], result["reward"], result["currency"]]
	show()
	retry_button.grab_focus()
