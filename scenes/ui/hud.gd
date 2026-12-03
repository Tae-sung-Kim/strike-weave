extends CanvasLayer
# 책임: 전투 HUD 표시만 한다(지금은 체력 바). 값은 Events 시그널로 받는다.

@onready var health_bar: ProgressBar = $HealthBar


func _ready() -> void:
	Events.player_health_changed.connect(_on_player_health_changed)


func _on_player_health_changed(current: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current
