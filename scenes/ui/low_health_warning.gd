class_name LowHealthWarning
extends ColorRect
# 책임: 체력이 적을 때 알린다. 체력 바를 천천히 깜빡이고 화면 가장자리를 옅게 붉힌다(가장자리는 깜빡이지 않는다: 눈 피로·적 예고 가림 방지).

const VIGNETTE: Shader = preload("res://shaders/vignette.gdshader")

## 체력 비율이 이 값 이하면 위험.
@export var ratio: float = 0.25
@export var edge_color: Color = Color(0.8, 0.05, 0.05)
@export var edge_strength: float = 0.4
## 붉어지기 시작하는 거리(가운데 0 ~ 모서리 약 1). 크면 가장자리만 물든다.
@export var edge_inner: float = 0.55
@export var blink_time: float = 0.5
@export var blink_alpha: float = 0.35

## 깜빡일 체력 바. HUD가 넣는다.
var bar: CanvasItem
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge: ShaderMaterial = ShaderMaterial.new()
	edge.shader = VIGNETTE
	edge.set_shader_parameter("tint", edge_color)
	edge.set_shader_parameter("strength", edge_strength)
	edge.set_shader_parameter("inner", edge_inner)
	edge.set_shader_parameter("outer", 1.0)
	material = edge
	hide()
	Events.player_health_changed.connect(_on_player_health_changed)


## 위험한가. 쓰러진 뒤(0)에는 알리지 않는다.
func is_low(current: int, max_hp: int) -> bool:
	return current > 0 and current <= max_hp * ratio


func _on_player_health_changed(current: int, max_hp: int) -> void:
	var low: bool = is_low(current, max_hp)
	if low == visible:
		return
	visible = low
	if _tween != null:
		_tween.kill()
	bar.self_modulate.a = 1.0
	if low:
		_tween = create_tween().set_loops()
		_tween.tween_property(bar, "self_modulate:a", blink_alpha, blink_time)
		_tween.tween_property(bar, "self_modulate:a", 1.0, blink_time)
