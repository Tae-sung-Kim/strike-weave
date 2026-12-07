class_name ComboPopups
extends Node2D
# 책임: 콤보 배율 글자(Events.combo_landed)를 맞은 자리에 띄운다. 배율이 클수록 크고, 나타날 때 툭 튄다. Label은 풀로 다시 쓴다.
# Arena의 자식, 원점(0, 0)에 둔다(자식 position = 월드 좌표).

## true = 배율 숫자(회색 박스, 밸런스 확인용), false = 단어(출시용).
@export var show_multiplier_numbers: bool = true
@export var bonus_color: Color = Color(0.4, 1.0, 0.4)
## 배율이 big_multiplier 이상이면 이 색.
@export var big_color: Color = Color(1.0, 0.85, 0.3)
@export var big_multiplier: float = 2.0
@export var penalty_color: Color = Color(1.0, 0.4, 0.4)
@export var bonus_word: String = "COMBO_BONUS"
@export var penalty_word: String = "COMBO_PENALTY"
@export_group("Size")
## 보너스 글자 크기: 배율 ×1 → min, ×full_multiplier 이상 → max.
@export var min_font_size: int = 12
@export var max_font_size: int = 24
@export var full_multiplier: float = 3.0
@export var penalty_font_size: int = 10
@export var outline_size: int = 2
@export_group("Motion")
@export var popup_offset: Vector2 = Vector2(-12.0, -24.0)
@export var popup_rise: float = 14.0
@export var popup_time: float = 0.6
## 나타날 때 크기(1로 줄어든다)와 그 시간.
@export var punch_scale: float = 1.8
@export var punch_time: float = 0.12
## 속성 반응 이름(증기 폭발! 등): 배율 글자보다 위에, 가장 큰 글자로.
@export var reaction_offset: Vector2 = Vector2(-28.0, -40.0)
@export var reaction_suffix: String = "!"

var _idle: Array[Label] = []


func _ready() -> void:
	Events.combo_landed.connect(_on_combo_landed)
	Events.reaction_triggered.connect(_on_reaction_triggered)


func _on_combo_landed(multiplier: float, at: Vector2) -> void:
	var bonus: bool = multiplier > 1.0
	var label: Label = _acquire()
	if show_multiplier_numbers:
		label.text = "×%.1f" % multiplier
	else:
		label.text = tr(bonus_word if bonus else penalty_word)
	label.modulate = (big_color if multiplier >= big_multiplier else bonus_color) if bonus else penalty_color
	label.add_theme_font_size_override("font_size", font_size_for(multiplier))
	label.position = at + popup_offset
	label.pivot_offset = label.get_minimum_size() / 2.0
	label.scale = Vector2.ONE * punch_scale
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, punch_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - popup_rise, popup_time)
	tween.parallel().tween_property(label, "modulate:a", 0.0, popup_time).set_delay(punch_time)
	tween.tween_callback(_release.bind(label))


func font_size_for(multiplier: float) -> int:
	if multiplier <= 1.0:
		return penalty_font_size
	var t: float = clampf((multiplier - 1.0) / (full_multiplier - 1.0), 0.0, 1.0)
	return roundi(lerpf(min_font_size, max_font_size, t))


func _acquire() -> Label:
	var label: Label
	if _idle.is_empty():
		label = Label.new()
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", outline_size)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	else:
		label = _idle.pop_back()
		label.show()
	return label


func _release(label: Label) -> void:
	label.hide()
	_idle.append(label)


func _on_reaction_triggered(reaction_name: String, at: Vector2, color: Color) -> void:
	var label: Label = _acquire()
	label.text = reaction_name + reaction_suffix
	label.modulate = color
	label.add_theme_font_size_override("font_size", max_font_size)
	label.position = at + reaction_offset
	label.pivot_offset = label.get_minimum_size() / 2.0
	label.scale = Vector2.ONE * punch_scale
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, punch_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - popup_rise, popup_time)
	tween.parallel().tween_property(label, "modulate:a", 0.0, popup_time).set_delay(punch_time)
	tween.tween_callback(_release.bind(label))
