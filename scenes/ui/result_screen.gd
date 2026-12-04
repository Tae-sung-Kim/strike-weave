extends CanvasLayer
# 책임: 판 결과(승패, 웨이브, 처치, 레벨, 재화)를 보여 주고 다시 하기·메인으로를 알린다. 멈춘 동안 동작한다.

@export var victory_text: String = "승리!"
@export var defeat_text: String = "패배"
@export var victory_color: Color = Color(1.0, 0.85, 0.3)
@export var defeat_color: Color = Color(1.0, 0.4, 0.4)
## 순서: 웨이브, 전체 웨이브, 처치, 레벨, 얻은 재화, 보유 재화.
@export_multiline var body_format: String = "웨이브 %d / %d\n처치 %d\n레벨 %d\n\n재화 +%d (보유 %d)"

@export var pop_time: float = 0.18
@export var pop_from_scale: float = 0.9

var _pop_tween: Tween

@onready var root: Control = $Root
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
	_pop_in()
	retry_button.grab_focus()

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
