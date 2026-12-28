class_name GroundMark
extends Node2D
# 책임: 속성 스킬이 바닥에 잠깐 남기는 자국과 빛(불 = 그을음, 얼음 = 서리, 번개·땅 = 갈라진 금, 물 = 물결, 독 = 거품, 바람 = 소용돌이). 그림뿐이고 판정은 없다.
# MarkPool이 꺼내 play()하고, 다 사라지면 released로 돌려받는다. 모양은 놓을 때 한 번만 새로 뽑아 그린다(매 프레임 그리지 않음).

signal released(mark: GroundMark)

## SCORCH = 울퉁불퉁한 얼룩과 불씨, FROST = 옅은 얼룩과 가지 친 결정, CRACK = 지그재그로 갈라진 금, RIPPLE = 퍼지는 물결 고리, BUBBLE = 얼룩과 거품 방울, SWIRL = 안에서 밖으로 휘는 줄기.
## 새 값은 맨 뒤에 붙인다(.tscn은 숫자로 저장).
enum Style { SCORCH, FROST, CRACK, RIPPLE, BUBBLE, SWIRL }

const BLOB_POINTS: int = 18

@export var style: Style = Style.SCORCH
## 얼룩 색(바닥에 덮는 색)과 결정·금 선 색.
@export var stain_color: Color = Color(0.05, 0.03, 0.03, 0.5)
@export var line_color: Color = Color(0.0, 0.0, 0.0, 0.6)
## 더하기 블렌드로 빛나는 색(불씨·선·둥근 빛).
@export var glow_color: Color = Color(1.0, 0.45, 0.1, 0.8)
@export var line_width: float = 1.0
## 바깥으로 뻗는 선(FROST·CRACK) 또는 불씨(SCORCH) 개수.
@export var ray_count: int = 7
## 빛이 꺼지는 시간, 자국이 그대로 있는 시간, 자국이 사라지는 시간(초). 빛은 자국보다 먼저 꺼져야 한다.
@export var glow_time: float = 0.45
@export var hold_time: float = 0.5
@export var fade_time: float = 0.6

## 모든 자국이 같이 쓰는 둥근 빛 그림.
static var _soft: GradientTexture2D

var _glow: Node2D
var _tween: Tween
var _radius: float = 0.0
var _stain: PackedVector2Array = []
var _core: PackedVector2Array = []
var _lines: Array[PackedVector2Array] = []
var _embers: PackedVector2Array = []


func _ready() -> void:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.width = 32
		_soft.height = 32
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.gradient = Gradient.new()
		_soft.gradient.set_color(0, Color.WHITE)
		_soft.gradient.set_color(1, Color(1, 1, 1, 0))
	_glow = Node2D.new()
	var add_blend: CanvasItemMaterial = CanvasItemMaterial.new()
	add_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add_blend
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


## at(월드)에 반지름 radius 자국을 남긴다. power = 빛 세기 배율(콤보가 이어질수록 크게), alpha = 진하기, hold_scale = 남는 시간 배율.
func play(at: Vector2, radius: float, power: float = 1.0, alpha: float = 1.0, hold_scale: float = 1.0) -> void:
	_kill()
	global_position = at
	_radius = radius
	_reshape()
	modulate.a = alpha
	_glow.modulate = Color(power, power, power, 1.0)
	queue_redraw()
	_glow.queue_redraw()
	_tween = create_tween()
	_tween.tween_property(_glow, "modulate:a", 0.0, glow_time)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, fade_time).set_delay(hold_time * hold_scale)
	_tween.tween_callback(released.emit.bind(self))


func reset() -> void:
	_kill()
	modulate = Color.WHITE
	_glow.modulate = Color.WHITE


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _reshape() -> void:
	_lines.clear()
	_embers.clear()
	_stain = _blob(_radius, 0.3)
	_core = _blob(_radius * 0.6, 0.35)
	var turn: float = randf() * TAU
	for i in ray_count:
		var angle: float = turn + TAU * (i + randf_range(-0.25, 0.25)) / ray_count
		var length: float = _radius * randf_range(0.65, 1.1)
		if style == Style.SCORCH:
			_embers.append(Vector2.from_angle(angle) * length * randf_range(0.3, 0.9))
		elif style == Style.FROST:
			_add_crystal(angle, length)
		elif style == Style.CRACK:
			_add_crack(angle, length)
		elif style == Style.RIPPLE:
			_lines.append(_ring(Vector2.ZERO, _radius * (i + 1) / ray_count))
		elif style == Style.BUBBLE:
			_lines.append(_ring(Vector2.from_angle(angle) * length * randf_range(0.2, 0.75), _radius * randf_range(0.06, 0.16)))
		else:
			_add_swirl(angle, length)


## 울퉁불퉁한 원.
func _blob(radius: float, rough: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i in BLOB_POINTS:
		points.append(Vector2.from_angle(TAU * i / BLOB_POINTS) * radius * randf_range(1.0 - rough, 1.0))
	return points


## 닫힌 원(물결 고리, 거품).
func _ring(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i in BLOB_POINTS + 1:
		points.append(center + Vector2.from_angle(TAU * i / BLOB_POINTS) * radius)
	return points


## 가운데 가까이에서 바깥으로 휘어 나가는 줄기.
func _add_swirl(angle: float, length: float) -> void:
	var points: PackedVector2Array = []
	for i in 9:
		var t: float = i / 8.0
		points.append(Vector2.from_angle(angle + t * 1.9) * length * lerpf(0.25, 1.0, t))
	_lines.append(points)


## 곧은 줄기 + 양쪽으로 60도 가지 두 쌍(눈 결정).
func _add_crystal(angle: float, length: float) -> void:
	var dir: Vector2 = Vector2.from_angle(angle)
	_lines.append(PackedVector2Array([Vector2.ZERO, dir * length]))
	for ratio: float in [0.45, 0.7]:
		for side: float in [-1.0, 1.0]:
			var from: Vector2 = dir * length * ratio
			_lines.append(PackedVector2Array([from, from + dir.rotated(side * PI / 3.0) * length * (1.0 - ratio) * 0.6]))


## 지그재그 금 + 중간에서 갈라지는 가지 하나.
func _add_crack(angle: float, length: float) -> void:
	var dir: Vector2 = Vector2.from_angle(angle)
	var points: PackedVector2Array = [Vector2.ZERO]
	for i in range(1, 5):
		points.append(dir * length * i / 4.0 + dir.orthogonal() * randf_range(-0.12, 0.12) * _radius)
	_lines.append(points)
	var fork: Vector2 = dir.rotated(randf_range(0.5, 0.9) * (1.0 if randf() < 0.5 else -1.0)) * length * 0.4
	_lines.append(PackedVector2Array([points[2], points[2] + fork]))


func _draw() -> void:
	if _stain.is_empty():
		return
	draw_colored_polygon(_stain, Color(stain_color, stain_color.a * 0.5))
	draw_colored_polygon(_core, stain_color)
	for line in _lines:
		draw_polyline(line, line_color, line_width)


func _draw_glow() -> void:
	if _stain.is_empty():
		return
	_glow.draw_texture_rect(_soft, Rect2(-Vector2.ONE * _radius * 1.3, Vector2.ONE * _radius * 2.6), false, Color(glow_color, glow_color.a * 0.5))
	for line in _lines:
		_glow.draw_polyline(line, glow_color, line_width)
	for p in _embers:
		_glow.draw_rect(Rect2(p - Vector2.ONE, Vector2.ONE * 2.0), glow_color)
