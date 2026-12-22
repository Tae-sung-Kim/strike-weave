class_name RewardIndicator
extends Label
# 책임: 보유 재화와 이번 판에 쌓인 재화 표시. Events.reward_changed를 받아 "재화 보유 (+이번 판)"을 보이고, 늘 때 작게 튄다.

@export var text_format: String = "HUD_REWARD"
@export var color: Color = Color(1.0, 0.85, 0.3)
@export var punch_scale: float = 1.25
@export var punch_time: float = 0.1

var _shown: int = -1
var _tween: Tween


func _ready() -> void:
	theme_type_variation = &"LabelMedium"
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 2)
	pivot_offset = Vector2(0, 6)
	Events.reward_changed.connect(_on_reward_changed)


func _on_reward_changed(amount: int) -> void:
	text = tr(text_format) % [NumberFormat.group(SaveManager.get_currency()), NumberFormat.group(amount)]
	if amount > _shown and _shown >= 0:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		scale = Vector2.ONE * punch_scale
		# 단계 클리어 창이 게임을 멈춰도 커진 채로 남지 않게 끝까지 돈다.
		_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_tween.tween_property(self, "scale", Vector2.ONE, punch_time)
	_shown = amount
