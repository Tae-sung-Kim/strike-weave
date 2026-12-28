class_name LightningArcs
extends Node2D
# 지그재그 번개 줄기 여러 개. 중심 근처에서 바깥으로 뻗고, flicker_interval마다 모양을 새로 뽑아 지직거린다.
# duration > 0 = restart() 뒤 그 시간 동안만(타격 번쩍), 0 = 보이는 동안 계속(마법탄 몸·감전된 적).
# 줄기마다 넓고 흐린 선 + 가는 밝은 선(더하기 블렌드). 점은 set_point_position으로 바꿔 매번 할당하지 않는다.
# BurstEffect의 자식이면 restart()/stop()이 같이 불린다.

@export var arc_count: int = 3
@export var length: float = 14.0
## 줄기 시작점이 중심에서 떨어진 거리(최대).
@export var start_radius: float = 2.0
@export var segments: int = 5
## 지그재그 폭(px).
@export var jitter: float = 3.0
@export var flicker_interval: float = 0.05
@export var duration: float = 0.0
@export var core_color: Color = Color(1.0, 1.0, 0.85, 1.0)
@export var glow_color: Color = Color(1.0, 0.9, 0.3, 0.35)
@export var core_width: float = 1.0
@export var glow_width: float = 3.5

var _cores: Array[Line2D] = []
var _glows: Array[Line2D] = []
var _flicker_left: float = 0.0
var _left: float = 0.0


func _ready() -> void:
	var add_blend: CanvasItemMaterial = CanvasItemMaterial.new()
	add_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in arc_count:
		_glows.append(_make_line(glow_width, glow_color, add_blend))
		_cores.append(_make_line(core_width, core_color, add_blend))
	_reshape()
	if duration > 0.0:
		stop()


func restart() -> void:
	_left = duration
	_flicker_left = 0.0
	show()
	set_process(true)


## 보이는 줄기 수 = arc_count × density(최소 1개, 최대 arc_count개).
func set_density(density: float) -> void:
	var shown: int = clampi(roundi(arc_count * density), 1, arc_count)
	for i in arc_count:
		_cores[i].visible = i < shown
		_glows[i].visible = i < shown


func stop() -> void:
	hide()
	set_process(false)


func _process(delta: float) -> void:
	if duration > 0.0:
		_left -= delta
		if _left <= 0.0:
			stop()
			return
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		_flicker_left = flicker_interval
		_reshape()


func _reshape() -> void:
	for i in arc_count:
		var dir: Vector2 = Vector2.from_angle(randf() * TAU)
		var side: Vector2 = dir.orthogonal()
		var start: Vector2 = dir * randf() * start_radius
		var arc_length: float = length * randf_range(0.6, 1.0)
		for s in segments + 1:
			var t: float = float(s) / segments
			# 양 끝은 덜 흔들리고 가운데가 많이 흔들린다.
			var wobble: float = randf_range(-jitter, jitter) * sin(t * PI) if s > 0 else 0.0
			var p: Vector2 = start + dir * arc_length * t + side * wobble
			_cores[i].set_point_position(s, p)
			_glows[i].set_point_position(s, p)


func _make_line(width: float, color: Color, mat: Material) -> Line2D:
	var line: Line2D = Line2D.new()
	line.width = width
	line.default_color = color
	line.material = mat
	for s in segments + 1:
		line.add_point(Vector2.ZERO)
	add_child(line)
	return line
