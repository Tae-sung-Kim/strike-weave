class_name ScreenFade
extends CanvasLayer
# 화면 전환 페이드: cover()로 검게 덮고(끝날 때까지 await), 씬을 바꾼 뒤 reveal()로 걷어 낸다. RunManager가 자식으로 든다.
# 덮는 동안은 클릭을 막는다. 멈춤 중에도 돈다.

@export var cover_time: float = 0.25
@export var reveal_time: float = 0.25
@export var color: Color = Color(0.02, 0.02, 0.05)

var _rect: ColorRect
var _tween: Tween


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.color = Color(color, 0.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


func cover() -> void:
	_kill()
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_tween = create_tween()
	_tween.tween_property(_rect, "color:a", 1.0, cover_time)
	await _tween.finished


func reveal() -> void:
	_kill()
	_tween = create_tween()
	_tween.tween_property(_rect, "color:a", 0.0, reveal_time)
	_tween.tween_callback(func() -> void: _rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
