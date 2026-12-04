extends Node2D
# 눈 깜빡임: 가끔 세로로 납작해졌다 돌아온다(이 노드 아래 눈 도형 전체). 풀에서 다시 나오면 처음 상태로.

@export var interval_min: float = 2.0
@export var interval_max: float = 5.0
@export var close_time: float = 0.06
@export var closed_scale: float = 0.15

var _left: float = 0.0
var _tween: Tween


func _enter_tree() -> void:
	if _tween != null:
		_tween.kill()
	scale = Vector2.ONE
	_left = randf_range(interval_min, interval_max)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = randf_range(interval_min, interval_max)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale:y", closed_scale, close_time)
	_tween.tween_property(self, "scale:y", 1.0, close_time)
