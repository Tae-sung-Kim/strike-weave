class_name WeaponVisual
extends Node
# 책임: 무기 강화 단계별 겉모습. 그림 없이 Line2D·CPUParticles2D·Tween으로 단계마다 하나씩 더한다.
# 기본 단계: 1 = 무기 선 색, 2 = 빛 테두리, 3 = 베기 궤적, 4 = 끝 불꽃, 5 = 금색 + 빛 숨쉬기(단계는 @export).

## 무기(조준선)와 베기 이펙트. Player 씬에서 연결한다.
@export var weapon_line: Line2D
@export var slash_effect: Polygon2D

@export_group("From Level")
@export var color_from: int = 1
@export var glow_from: int = 2
@export var trail_from: int = 3
@export var sparks_from: int = 4
## 금색, 불꽃 두 배, 빛 숨쉬기.
@export var max_look_from: int = 5

@export_group("Look")
@export var level_1_color: Color = Color(1.0, 0.6, 0.2)
@export var max_level_color: Color = Color(1.0, 0.85, 0.35)
@export var glow_width: float = 6.0
@export var glow_alpha: float = 0.35
@export var trail_width: float = 1.5
@export var trail_color: Color = Color(1, 1, 1, 0.9)
@export var spark_amount: int = 12
@export var spark_lifetime: float = 0.4
@export var spark_speed: float = 18.0
@export var spark_color: Color = Color(1.0, 0.55, 0.15)
@export var pulse_time: float = 0.6
@export var pulse_min_alpha: float = 0.15

var _glow: Line2D
var _pulse_tween: Tween


## 단계에 맞게 효과를 켠다. 베기 궤적은 SkillEffects가 그리므로 그 선을 돌려준다(trail_from 미만이면 null).
func apply(level: int) -> Line2D:
	var color: Color = weapon_line.default_color
	if level >= color_from:
		color = level_1_color
	if level >= max_look_from:
		color = max_level_color
	weapon_line.default_color = color
	if level >= glow_from:
		_glow = Line2D.new()
		_glow.points = weapon_line.points
		_glow.width = glow_width
		_glow.default_color = Color(color, glow_alpha)
		_glow.show_behind_parent = true
		weapon_line.add_child(_glow)
	var trail: Line2D = null
	if level >= trail_from:
		trail = Line2D.new()
		trail.width = trail_width
		trail.default_color = trail_color
		slash_effect.add_child(trail)
	if level >= sparks_from:
		var sparks: CPUParticles2D = CPUParticles2D.new()
		sparks.position = weapon_line.points[weapon_line.points.size() - 1]
		sparks.amount = spark_amount * (2 if level >= max_look_from else 1)
		sparks.lifetime = spark_lifetime
		sparks.spread = 180.0
		sparks.gravity = Vector2.ZERO
		sparks.initial_velocity_min = spark_speed * 0.5
		sparks.initial_velocity_max = spark_speed
		sparks.color = spark_color
		weapon_line.add_child(sparks)
	if level >= max_look_from and _glow != null:
		_pulse_tween = create_tween().set_loops()
		_pulse_tween.tween_property(_glow, "modulate:a", pulse_min_alpha / glow_alpha, pulse_time)
		_pulse_tween.tween_property(_glow, "modulate:a", 1.0, pulse_time)
	return trail
