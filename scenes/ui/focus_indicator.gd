class_name FocusIndicator
extends Label
# 책임: 집중(지팡이) 쌓임 표시(HIT·COMBO 아래, 오른쪽 정렬). Events.focus_changed를 받아 "집중 ×3 +14%"를 띄우고, 초기화될 시간이 지나면 사라진다.

@export var text_format: String = "HUD_FOCUS"
@export var color: Color = Color(0.8, 0.65, 1.0)
@export var punch_scale: float = 1.3
@export var punch_time: float = 0.1
@export var fade_time: float = 0.25

var _tween: Tween


func _ready() -> void:
	theme_type_variation = &"LabelMedium"
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 2)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pivot_offset = Vector2(172, 6)
	modulate.a = 0.0
	Events.focus_changed.connect(_on_focus_changed)


func _on_focus_changed(count: int, bonus: float, hold_time: float) -> void:
	text = tr(text_format) % [count, roundi(bonus * 100.0)]
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 1.0
	scale = Vector2.ONE * punch_scale
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, punch_time)
	_tween.tween_interval(maxf(0.0, hold_time - punch_time))
	_tween.tween_property(self, "modulate:a", 0.0, fade_time)
