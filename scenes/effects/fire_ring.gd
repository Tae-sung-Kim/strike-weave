class_name FireRing
extends Node2D
# 바깥으로 퍼지며 가늘어지는 고리(융해 폭발). BurstEffect의 자식이면 restart()/stop()이 같이 불린다.

@export var radius: float = 34.0
@export var start_radius: float = 6.0
@export var width: float = 9.0
@export var duration: float = 0.35
@export var segments: int = 28
## 안쪽(뜨거운) 선 색과 바깥(넓고 흐린) 선 색.
@export var core_color: Color = Color(1.0, 0.95, 0.7, 1.0)
@export var glow_color: Color = Color(1.0, 0.45, 0.1, 0.6)

var _left: float = 0.0


func _ready() -> void:
	var add_blend: CanvasItemMaterial = CanvasItemMaterial.new()
	add_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_blend
	stop()


func restart() -> void:
	_left = duration
	show()
	set_process(true)
	queue_redraw()


func stop() -> void:
	hide()
	set_process(false)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		stop()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = 1.0 - _left / duration
	# 처음에 빠르고 끝에서 느려진다.
	var r: float = lerpf(start_radius, radius, 1.0 - pow(1.0 - t, 3.0))
	var fade: float = 1.0 - t
	draw_arc(Vector2.ZERO, r, 0.0, TAU, segments, Color(glow_color, glow_color.a * fade), width * fade + 1.0)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, segments, Color(core_color, core_color.a * fade), width * fade * 0.35 + 0.5)
