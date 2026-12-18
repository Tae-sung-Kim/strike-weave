class_name MenuAtmosphere
extends Node2D
# 책임: 메인 메뉴 던전 분위기(그림 파일 없이 _draw). 천장 쪽 어둠, 제목 뒤로 비스듬히 떨어지는 희미한 빛줄기, 바닥에 천천히 흐르는 안개.
# 바닥·벽·횃불 위, 메뉴 글자 아래에 둔다. 모든 값은 에디터에서 조정한다.

@export var screen_size: Vector2 = Vector2(640, 360)
@export_group("Ceiling")
## 위에서 내려오는 어둠의 높이와 진하기.
@export var ceiling_height: float = 120.0
@export var ceiling_color: Color = Color(0.0, 0.0, 0.02, 0.7)
@export_group("Light shaft")
## 빛줄기 윗변 가운데 x, 윗변·아랫변 폭, 아래로 내려가며 오른쪽으로 비껴가는 정도.
@export var shaft_x: float = 300.0
@export var shaft_top_width: float = 70.0
@export var shaft_bottom_width: float = 220.0
@export var shaft_lean: float = 60.0
@export var shaft_color: Color = Color(1.0, 0.85, 0.6, 0.07)
## 빛줄기가 숨쉬듯 밝아졌다 어두워지는 폭과 주기(초).
@export var shaft_pulse: float = 0.3
@export var shaft_period: float = 5.0
@export_group("Fog")
@export var fog_count: int = 9
@export var fog_y: float = 330.0
@export var fog_radius: Vector2 = Vector2(90.0, 22.0)
@export var fog_color: Color = Color(0.45, 0.42, 0.55, 0.09)
## 안개가 옆으로 흐르는 속도(px/초).
@export var fog_speed: float = 6.0

var _time: float = 0.0
var _fog_offsets: PackedFloat32Array = []


func _ready() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for i in fog_count:
		_fog_offsets.append(rng.randf())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	_draw_ceiling()
	_draw_shaft()
	_draw_fog()


func _draw_ceiling() -> void:
	var clear: Color = Color(ceiling_color, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(screen_size.x, 0), Vector2(screen_size.x, ceiling_height), Vector2(0, ceiling_height)]),
		PackedColorArray([ceiling_color, ceiling_color, clear, clear]))


func _draw_shaft() -> void:
	var glow: float = 1.0 + shaft_pulse * sin(_time * TAU / shaft_period)
	var top: Color = Color(shaft_color, shaft_color.a * glow)
	var bottom: Color = Color(shaft_color, 0.0)
	var bx: float = shaft_x + shaft_lean
	draw_polygon(PackedVector2Array([
		Vector2(shaft_x - shaft_top_width / 2.0, 0), Vector2(shaft_x + shaft_top_width / 2.0, 0),
		Vector2(bx + shaft_bottom_width / 2.0, screen_size.y), Vector2(bx - shaft_bottom_width / 2.0, screen_size.y)]),
		PackedColorArray([top, top, bottom, bottom]))


## 납작한 타원 여러 개가 서로 다른 속도로 옆으로 흐른다(화면 밖으로 나가면 반대편에서 다시 들어온다).
func _draw_fog() -> void:
	var span: float = screen_size.x + fog_radius.x * 2.0
	for i in _fog_offsets.size():
		var seed: float = _fog_offsets[i]
		var x: float = fposmod(seed * span + _time * fog_speed * (0.6 + seed), span) - fog_radius.x
		var y: float = fog_y + sin(_time * 0.4 + seed * TAU) * 4.0 + (seed - 0.5) * 24.0
		draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, fog_radius.y / fog_radius.x))
		draw_circle(Vector2.ZERO, fog_radius.x, fog_color)
		draw_circle(Vector2.ZERO, fog_radius.x * 0.6, fog_color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
