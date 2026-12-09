class_name EnemyShield
extends Node2D
# 책임: 방패형 적의 앞 방패 그림(_draw 호)과 막기 판정 창구. 타깃 쪽으로 돌고, 깨지면 튀며 사라진다.
# Enemy가 _ready에서 만들어 붙이고 reset마다 setup한다. 방패가 없는 적은 숨긴 채 아무 일도 안 한다.
# shortcut: 코드로 만든 노드라 @export 값은 스크립트 기본값이다. 적마다 다른 모양이 필요하면 EnemyData로 뺀다.

@export var radius: float = 13.0
@export var width: float = 3.0
@export var color: Color = Color(0.7, 0.85, 1.0, 0.9)
@export var points: int = 10
## 깨질 때 커지며 사라지는 크기·시간.
@export var break_scale: float = 1.8
@export var break_time: float = 0.2

var _arc_deg: float = 0.0
var _damage_scale: float = 1.0
var _break_tags: Array[StringName] = []
var _turn_speed: float = 0.0
var _broken: bool = false
var _tween: Tween


func setup(data: EnemyData) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_arc_deg = data.shield_arc_deg
	_damage_scale = data.shield_damage_scale
	_break_tags = data.shield_break_tags
	_turn_speed = data.shield_turn_speed
	_broken = false
	rotation = 0.0
	scale = Vector2.ONE * data.visual_scale
	modulate.a = 1.0
	visible = _arc_deg > 0.0
	queue_redraw()


## 바라보는 방향(타깃 쪽)으로 turn_speed까지만 돈다. 매 물리 프레임 Enemy가 부른다.
func face(dir: Vector2, delta: float) -> void:
	if visible and not _broken and dir != Vector2.ZERO:
		rotation = Shield.turn(rotation, dir.angle(), _turn_speed, delta)


## 이 타격의 대미지 배율. 깨는 태그면 깨고 1, 앞에서 맞으면 damage_scale.
func damage_scale(to_attacker: Vector2, tags: Array[StringName]) -> float:
	if _arc_deg <= 0.0 or _broken:
		return 1.0
	if Shield.breaks(tags, _break_tags):
		_break()
		return 1.0
	return _damage_scale if Shield.blocks(Vector2.from_angle(rotation), to_attacker, _arc_deg) else 1.0


func _break() -> void:
	_broken = true
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "scale", scale * break_scale, break_time)
	_tween.tween_property(self, "modulate:a", 0.0, break_time)


func _draw() -> void:
	if _arc_deg <= 0.0:
		return
	var half: float = deg_to_rad(_arc_deg) / 2.0
	draw_arc(Vector2.ZERO, radius, -half, half, points, color, width)


## 죽을 때: 깨짐 연출을 끊고 숨긴다(사망 연출은 Visual만 줄이므로).
func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	hide()
