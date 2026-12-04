extends Control
# 책임: 메인 화면. 보유 재화를 보여 주고 시작(RunManager가 아레나로 보냄)·종료.

## %d = 보유 재화.
@export var currency_format: String = "재화 %d"

@onready var title: Label = $Title
@onready var currency_label: Label = $Currency
@onready var start_button: Button = $Buttons/Start
@onready var quit_button: Button = $Buttons/Quit


func _ready() -> void:
	# 게임 이름(가제)은 프로젝트 설정 한 곳에만 둔다.
	title.text = ProjectSettings.get_setting("application/config/name")
	currency_label.text = currency_format % SaveManager.get_currency()
	start_button.pressed.connect(Events.run_start_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	start_button.grab_focus()
