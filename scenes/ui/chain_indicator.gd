class_name ChainIndicator
extends Label
# 책임: 스킬 연속 수와 콤보 강화 표시(집중 표시 아래, 오른쪽 정렬). Events.combo_chain_changed를 받아
# "스킬 연속 3 · 강화 ×2"를 띄우고, 이어 쓸 시간이 지나 연속이 끊기면 사라진다.

@export var chain_format: String = "HUD_CHAIN"
@export var boost_format: String = "HUD_CHAIN_BOOST"
## 이 수 이상일 때만 보여 준다.
@export var min_shown: int = 2
@export var color: Color = Color(0.9, 0.9, 0.9)
@export var boost_color: Color = Color(1.0, 0.8, 0.3)
@export var punch_scale: float = 1.3
@export var punch_time: float = 0.1
@export var fade_time: float = 0.25

var _tween: Tween


func _ready() -> void:
	theme_type_variation = &"LabelMedium"
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 2)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pivot_offset = Vector2(172, 6)
	modulate.a = 0.0
	Events.combo_chain_changed.connect(_on_chain_changed)


func _on_chain_changed(chain: int, count: int, hold_time: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if chain < min_shown:
		modulate.a = 0.0
		return
	var boosted: bool = count > 1
	text = tr(boost_format) % [chain, count] if boosted else tr(chain_format) % chain
	add_theme_color_override("font_color", boost_color if boosted else color)
	modulate.a = 1.0
	scale = Vector2.ONE * punch_scale
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, punch_time)
	_tween.tween_interval(maxf(0.0, hold_time - punch_time))
	_tween.tween_property(self, "modulate:a", 0.0, fade_time)
