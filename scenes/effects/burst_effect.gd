class_name BurstEffect
extends CPUParticles2D
# 한 번 터지는 파티클(타격 불꽃, 사망 폭발). EffectPool이 꺼내 play()하고, 다 끝나면 released로 돌려받는다.
# 개수·속도·수명은 씬(.tscn)에서 정한다. 색은 color(× color_ramp의 투명도)로 바꾼다.

signal released(effect: BurstEffect)


func _ready() -> void:
	one_shot = true
	emitting = false
	finished.connect(_on_finished)


## at(월드)에서 direction 쪽으로 터진다. ZERO면 사방. size = 크기 배율(큰 적은 크게).
func play(at: Vector2, direction: Vector2, tint: Color, size: float) -> void:
	global_position = at
	rotation = direction.angle() if direction != Vector2.ZERO else 0.0
	scale = Vector2.ONE * size
	color = tint
	restart()


func reset() -> void:
	emitting = false
	rotation = 0.0
	scale = Vector2.ONE
	color = Color.WHITE


func _on_finished() -> void:
	released.emit(self)
