extends Polygon2D
# 책임: 보석이 가끔 반짝인다(밝아졌다 돌아오는 것을 계속 반복). 겉모습만 바꾸고 판정과 무관.

## 한 번 반짝이는 시간(초)과 다음 반짝임까지 쉬는 시간.
@export var flash_time: float = 0.25
@export var pause_time: float = 1.6
## 반짝일 때 곱해지는 밝기(1보다 크면 더 밝다).
@export var flash_brightness: float = 2.2


func _ready() -> void:
	var tween: Tween = create_tween().set_loops()
	tween.tween_property(self, "modulate", Color(flash_brightness, flash_brightness, flash_brightness, 1.0), flash_time * 0.4)
	tween.tween_property(self, "modulate", Color.WHITE, flash_time * 0.6)
	tween.tween_interval(pause_time)
