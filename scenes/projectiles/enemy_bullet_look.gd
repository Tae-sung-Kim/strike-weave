class_name EnemyBulletLook
extends Node2D
# 책임: 적 투사체 겉모습. 쏜 적의 속성마다 모양이 다르고 색은 ElementData에서 온다. 앞이 +x(투사체가 날아가는 쪽).
# 어떤 속성이든 붉은 테두리를 둘러 내 투사체와 헷갈리지 않게 한다. 판정 크기는 모두 같다(씬의 CollisionShape2D).

@export var edge_color: Color = Color(0.6, 0.04, 0.1)
@export var edge_width: float = 1.5
## 속성 없는 적(일반 / 보스)의 색.
@export var plain_color: Color = Color(1.0, 0.35, 0.35)
@export var boss_color: Color = Color(1.0, 0.25, 0.5)
## 보스 투사체 크기 배율.
@export var boss_scale: float = 1.25

## 속성 → 몸 모양.
const SHAPES: Dictionary = {
	&"": [Vector2(5, 0), Vector2(3.5, 3.5), Vector2(0, 5), Vector2(-3.5, 3.5), Vector2(-5, 0), Vector2(-3.5, -3.5), Vector2(0, -5), Vector2(3.5, -3.5)],
	&"boss": [Vector2(8, 0), Vector2(1, 4.5), Vector2(-6, 0), Vector2(1, -4.5)],
	# 불꽃: 둥근 앞, 갈라진 꼬리.
	&"fire": [Vector2(5, 0), Vector2(3.5, 3.5), Vector2(0, 5), Vector2(-9, 5), Vector2(-5, 2), Vector2(-13, 0), Vector2(-5, -2), Vector2(-9, -5), Vector2(0, -5), Vector2(3.5, -3.5)],
	# 물방울: 둥근 앞, 뾰족한 뒤.
	&"water": [Vector2(5.5, 0), Vector2(4, 3.5), Vector2(0.5, 4.8), Vector2(-4, 2.8), Vector2(-11, 0), Vector2(-4, -2.8), Vector2(0.5, -4.8), Vector2(4, -3.5)],
	# 번개: 꺾인 화살.
	&"lightning": [Vector2(10, -1), Vector2(1, 5), Vector2(1.5, 1.5), Vector2(-10, 4), Vector2(-2, -4.5), Vector2(-1.5, -1.5)],
	# 바위: 울퉁불퉁한 덩어리.
	&"earth": [Vector2(6, -1), Vector2(4.5, 4), Vector2(-0.5, 6), Vector2(-5, 4), Vector2(-6, -1.5), Vector2(-2.5, -5.5), Vector2(3, -5)],
	# 바람: 앞으로 휜 칼날.
	&"wind": [Vector2(6, 0), Vector2(3, 5), Vector2(-4, 9), Vector2(0, 4), Vector2(1, 0), Vector2(0, -4), Vector2(-4, -9), Vector2(3, -5)],
	# 독: 부푼 방울.
	&"poison": [Vector2(5, 1), Vector2(3, 4.5), Vector2(-1.5, 5.5), Vector2(-6, 3), Vector2(-5, -1), Vector2(-6.5, -4), Vector2(-1, -5), Vector2(3.5, -4)],
}

var _shape: PackedVector2Array = PackedVector2Array()
var _color: Color = Color.WHITE
var _kind: StringName = &""


func show_for(data: EnemyData) -> void:
	_kind = data.element if SHAPES.has(data.element) else &""
	_color = plain_color
	if _kind == &"" and data.is_boss:
		_kind = &"boss"
		_color = boss_color
	for rune in RunManager.run_data().drop_runes:
		if rune.id == _kind:
			_color = Color(rune.color, 1.0)
	var size: float = boss_scale if data.is_boss else 1.0
	_shape = PackedVector2Array(SHAPES[_kind])
	for i in _shape.size():
		_shape[i] *= size
	queue_redraw()


func _draw() -> void:
	if _shape.is_empty():
		return
	draw_colored_polygon(_shape, _color)
	var line: PackedVector2Array = _shape.duplicate()
	line.append(_shape[0])
	draw_polyline(line, edge_color, edge_width)
	var light: Color = _color.lerp(Color.WHITE, 0.75)
	match _kind:
		&"earth":
			draw_line(Vector2(-3, -2), Vector2(0, 1), edge_color, 1.0)
			draw_line(Vector2(0, 1), Vector2(-1, 4), edge_color, 1.0)
		&"poison":
			draw_circle(Vector2(1.5, -1.5), 1.4, light)
			draw_circle(Vector2(-2.5, 1.8), 1.0, light)
			draw_circle(Vector2(-10, 1.5), 1.6, _color)
		&"lightning", &"wind":
			pass
		_:
			draw_circle(Vector2(0.5, 0), 2.0, light)
