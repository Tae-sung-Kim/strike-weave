class_name ComboPopups
extends Node2D
# 책임: 콤보 배율 글자(Events.combo_landed)와 속성 반응 이름을 맞은 자리에 띄운다. 배율이 클수록 조금 크고, 나타날 때 툭 튄다. Label은 풀로 다시 쓴다.
# 범위 공격으로 여러 적이 한꺼번에 맞아도 화면이 글자로 덮이지 않게: 가까이 같은 글자가 떠 있으면 새로 띄우지 않고, 떠 있는 개수에 한도를 둔다.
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
@export var min_font_size: int = 9
@export var max_font_size: int = 14
@export var full_multiplier: float = 3.0
@export var penalty_font_size: int = 8
## 속성 반응 이름 크기(배율 글자보다 조금 크게, 화면을 덮지 않을 만큼).
@export var reaction_font_size: int = 12
@export var outline_size: int = 2
@export_group("Motion")
@export var popup_offset: Vector2 = Vector2(-12.0, -24.0)
@export var popup_rise: float = 14.0
@export var popup_time: float = 0.5
## 나타날 때 크기(1로 줄어든다)와 그 시간.
@export var punch_scale: float = 1.3
@export var punch_time: float = 0.12
## 속성 반응 이름(증기 폭발! 등): 배율 글자보다 위에, 가장 큰 글자로.
@export var reaction_offset: Vector2 = Vector2(-20.0, -34.0)
@export var reaction_suffix: String = "!"

var _labels: LabelPool = LabelPool.new()
## 떠 있는 글자들(새 글자가 같은 자리에 겹치지 않게 위로 밀 때 쓴다).
var _active: Array[Label] = []
## 겹치는 것으로 보는 거리(가로, 세로)와 한 칸 밀 높이.
@export var stack_near: Vector2 = Vector2(70.0, 14.0)
@export var stack_step: float = 14.0
@export var stack_max: int = 5
## 같은 글자를 하나로 보는 거리: 이 안에 같은 글자가 떠 있으면 새로 띄우지 않는다.
@export var merge_near: float = 56.0
## 한꺼번에 떠 있는 글자 최대 개수(넘으면 새 글자를 건너뛴다).
@export var max_active: int = 10


func _ready() -> void:
	Events.combo_landed.connect(_on_combo_landed)
	Events.reaction_triggered.connect(_on_reaction_triggered)


func _on_combo_landed(multiplier: float, at: Vector2) -> void:
	var bonus: bool = multiplier > 1.0
	var text: String = "×%.1f" % multiplier if show_multiplier_numbers else tr(bonus_word if bonus else penalty_word)
	var color: Color = (big_color if multiplier >= big_multiplier else bonus_color) if bonus else penalty_color
	_pop(text, at + popup_offset, color, font_size_for(multiplier), max_active)


func font_size_for(multiplier: float) -> int:
	if multiplier <= 1.0:
		return penalty_font_size
	var t: float = clampf((multiplier - 1.0) / (full_multiplier - 1.0), 0.0, 1.0)
	return roundi(lerpf(min_font_size, max_font_size, t))


func _acquire() -> Label:
	return _labels.acquire(self, outline_size)


func _release(label: Label) -> void:
	_active.erase(label)
	_labels.release(label)


func _on_reaction_triggered(reaction_name: String, at: Vector2, color: Color) -> void:
	# 반응 이름은 드물고 중요해서 배율 글자 한도를 넘어도 띄운다(한도의 두 배까지).
	_pop(reaction_name + reaction_suffix, at + reaction_offset, color, reaction_font_size, max_active * 2)


## 글자 하나를 띄운다. 가까이 같은 글자가 떠 있거나 한도가 차면 건너뛴다(띄웠으면 true).
func _pop(text: String, pos: Vector2, color: Color, font_size: int, limit: int) -> bool:
	if _active.size() >= limit or _has_same(text, pos):
		return false
	var label: Label = _acquire()
	label.text = text
	label.modulate = color
	label.add_theme_font_size_override("font_size", font_size)
	label.position = _free_spot(pos)
	label.pivot_offset = label.get_minimum_size() / 2.0
	label.scale = Vector2.ONE * punch_scale
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, punch_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - popup_rise, popup_time)
	tween.parallel().tween_property(label, "modulate:a", 0.0, popup_time).set_delay(punch_time)
	_active.append(label)
	tween.tween_callback(_release.bind(label))
	return true


func _has_same(text: String, pos: Vector2) -> bool:
	for other in _active:
		if other.text == text and other.position.distance_to(pos) < merge_near + popup_rise:
			return true
	return false


## 가까이 이미 떠 있는 글자가 있으면 그 위로 한 칸씩 올려, 반응 이름과 배율이 서로 가리지 않게 한다.
func _free_spot(pos: Vector2) -> Vector2:
	for i in stack_max:
		var taken: bool = false
		for other in _active:
			if absf(other.position.x - pos.x) < stack_near.x and absf(other.position.y - pos.y) < stack_near.y:
				taken = true
				break
		if not taken:
			break
		pos.y -= stack_step
	return pos
