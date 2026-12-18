class_name DamageNumbers
extends Node2D
# 책임: 대미지 숫자(Events.damage_dealt)를 맞은 자리에 띄운다. 위로 튀어 올랐다가 포물선으로 떨어지며 사라진다. Label은 풀로 다시 쓴다.
# Arena의 자식, 원점(0, 0)에 둔다(자식 position = 월드 좌표). 콤보 배율 글자(ComboPopups)와 겹치지 않게 오른쪽 위로 띄운다.

@export_group("Color")
@export var normal_color: Color = Color.WHITE
## 콤보 보너스(배율 > 1).
@export var bonus_color: Color = Color(1.0, 0.85, 0.3)
## 콤보 감소(배율 < 1).
@export var penalty_color: Color = Color(1.0, 0.4, 0.4)
## 빗나감 글자(번역 키)와 색.
@export var miss_text: String = "HUD_MISS"
@export var miss_color: Color = Color(0.7, 0.72, 0.8)
@export_group("Size")
@export var normal_font_size: int = 8
@export var bonus_font_size: int = 9
@export var penalty_font_size: int = 7
@export var outline_size: int = 2
@export_group("Motion")
@export var start_offset: Vector2 = Vector2(6.0, -10.0)
## 옆으로 흩어지는 거리(px, 무작위 -spread ~ +spread).
@export var spread: float = 10.0
## 튀어 오르는 높이(px)와 시간, 그다음 떨어지는 거리(px).
@export var jump_height: float = 14.0
@export var rise_time: float = 0.18
@export var fall_distance: float = 8.0
@export var fall_time: float = 0.32
## 보너스는 나타날 때 이 크기에서 1로 줄어든다.
@export var bonus_punch_scale: float = 1.25
## 한꺼번에 떠 있는 숫자 최대 개수(적이 많을 때 화면·부하를 줄인다. 넘으면 일반 숫자는 건너뛰고, 콤보 숫자는 띄운다).
@export var max_active: int = 30
## 이 거리 안에 다른 숫자가 떠 있으면 건너뛴다(몰려 있는 적에게 숫자가 겹겹이 쌓이지 않게).
@export var crowd_near: float = 12.0

var _labels: LabelPool = LabelPool.new()
var _live: Array[Label] = []


func _ready() -> void:
	Events.damage_dealt.connect(_on_damage_dealt)
	Events.attack_missed.connect(_on_attack_missed)


func _on_damage_dealt(amount: int, at: Vector2, multiplier: float, _is_skill: bool) -> void:
	# 설정에서 끄면 일반 숫자는 안 띄운다(콤보 보너스·감소 숫자는 콤보 판단에 필요해 남긴다).
	if is_equal_approx(multiplier, 1.0) and (not SaveManager.get_setting("damage_numbers") or _labels.active >= max_active):
		return
	if _labels.active >= max_active * 2:
		return
	if _crowded(at + start_offset):
		return
	show_damage(amount, at, multiplier)


## 빗나감: 회색 "MISS" 글자.
func _on_attack_missed(at: Vector2) -> void:
	show_damage(0, at, 1.0, tr(miss_text))


func show_damage(amount: int, at: Vector2, multiplier: float, text: String = "") -> void:
	var label: Label = _acquire()
	label.text = text if text != "" else str(amount)
	label.modulate = miss_color if text != "" else color_for(multiplier)
	label.add_theme_font_size_override("font_size", font_size_for(multiplier) + (0 if text != "" else size_bonus(amount)))
	var start: Vector2 = at + start_offset
	label.position = start
	label.pivot_offset = label.get_minimum_size() / 2.0
	label.scale = Vector2.ONE * (bonus_punch_scale if multiplier > 1.0 and not is_equal_approx(multiplier, 1.0) else 1.0)
	var side: float = randf_range(-spread, spread)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, rise_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:x", start.x + side, rise_time + fall_time)
	tween.tween_property(label, "position:y", start.y - jump_height, rise_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", start.y - jump_height + fall_distance, fall_time).from(start.y - jump_height).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(rise_time)
	tween.tween_property(label, "modulate:a", 0.0, fall_time).set_delay(rise_time)
	tween.chain().tween_callback(_release.bind(label))


## 대미지가 클수록 글자를 키운다(FeelConfig.number_size_step마다 1pt, 최대 number_size_max_bonus).
func size_bonus(amount: int) -> int:
	var step: float = Feel.config.number_size_step
	if step <= 0.0:
		return 0
	return mini(int(amount / step), Feel.config.number_size_max_bonus)


func color_for(multiplier: float) -> Color:
	if is_equal_approx(multiplier, 1.0):
		return normal_color
	return bonus_color if multiplier > 1.0 else penalty_color


func font_size_for(multiplier: float) -> int:
	if is_equal_approx(multiplier, 1.0):
		return normal_font_size
	return bonus_font_size if multiplier > 1.0 else penalty_font_size


func _crowded(pos: Vector2) -> bool:
	for other in _live:
		if other.position.distance_to(pos) < crowd_near + jump_height:
			return true
	return false


func _acquire() -> Label:
	var label: Label = _labels.acquire(self, outline_size)
	_live.append(label)
	return label


func _release(label: Label) -> void:
	_live.erase(label)
	_labels.release(label)
