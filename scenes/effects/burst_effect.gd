class_name BurstEffect
extends CPUParticles2D
# 한 번 터지는 파티클(타격 불꽃, 사망 폭발). EffectPool이 꺼내 play()하고, 다 끝나면 released로 돌려받는다.
# 개수·속도·수명은 씬(.tscn)에서 정한다. 색은 color(× color_ramp의 투명도)로 바꾼다.
# 자식 CPUParticles2D(예: 사망 하얀 번쩍임)와 restart()/stop()이 있는 자식(LightningArcs)은 같이 터지고 꺼진다. 색은 자기 것을 쓴다. 끝 판정은 이 노드 기준이라 자식 수명이 더 짧아야 한다.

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
	for child in get_children():
		if child.has_method("restart"):
			child.restart()


func reset() -> void:
	emitting = false
	for child in get_children():
		if child is CPUParticles2D:
			child.emitting = false
		elif child.has_method("stop"):
			child.stop()
	rotation = 0.0
	scale = Vector2.ONE
	color = Color.WHITE


func _on_finished() -> void:
	released.emit(self)
