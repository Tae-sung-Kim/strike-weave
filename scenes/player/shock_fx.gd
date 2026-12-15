class_name ShockFx
extends Node2D
# 책임: 감전 중 플레이어 둘레에서 튀는 번개 줄기와 노란 테두리. 줄기 모양은 일정 간격마다 새로 뽑아 지직거리게 한다.

@export var bolt_count: int = 5
@export var inner_radius: float = 6.0
@export var outer_radius: float = 18.0
@export var segments: int = 4
@export var jitter: float = 4.0
@export var reshuffle_time: float = 0.05
@export var bolt_color: Color = Color(1.0, 0.95, 0.3, 0.95)
@export var bolt_width: float = 1.2

var _bolts: Array[Line2D] = []
var _timer: float = 0.0


func _ready() -> void:
	z_index = 10
	for i in bolt_count:
		var line: Line2D = Line2D.new()
		line.width = bolt_width
		line.default_color = bolt_color
		line.visible = false
		add_child(line)
		_bolts.append(line)


## shocked가 켜진 동안 줄기를 보이고 reshuffle_time마다 다시 그린다. 꺼지면 숨긴다.
func tick(shocked: bool, delta: float) -> void:
	if not shocked:
		if _bolts[0].visible:
			for line in _bolts:
				line.visible = false
		return
	_timer -= delta
	if _timer > 0.0 and _bolts[0].visible:
		return
	_timer = reshuffle_time
	for i in _bolts.size():
		_bolts[i].visible = true
		_bolts[i].points = bolt_points(i * TAU / _bolts.size() + randf() * 0.6, inner_radius, outer_radius, segments, jitter)


## 중심 쪽에서 바깥으로 angle 방향 지그재그 줄기의 점들(순수 계산, 난수는 jitter만).
static func bolt_points(angle: float, from_r: float, to_r: float, count: int, wobble: float) -> PackedVector2Array:
	var dir: Vector2 = Vector2.from_angle(angle)
	var side: Vector2 = dir.orthogonal()
	var pts: PackedVector2Array = PackedVector2Array()
	for i in count + 1:
		var t: float = float(i) / count
		var offset: float = 0.0 if i == 0 or i == count else randf_range(-wobble, wobble)
		pts.append(dir * lerpf(from_r, to_r, t) + side * offset)
	return pts
