class_name BurstEffect
extends CPUParticles2D
# 한 번 터지는 파티클(타격 불꽃, 사망 폭발). EffectPool이 꺼내 play()하고, 다 끝나면 released로 돌려받는다.
# 개수·속도·수명은 씬(.tscn)에서 정한다. 색은 color(× color_ramp의 투명도)로 바꾼다.
# 자식 CPUParticles2D(예: 사망 하얀 번쩍임)와 restart()/stop()이 있는 자식(LightningArcs)은 같이 터지고 꺼진다. 색은 자기 것을 쓴다. 끝 판정은 이 노드 기준이라 자식 수명이 더 짧아야 한다.

signal released(effect: BurstEffect)

## 지금 개수 배율과 씬에 적힌 원래 개수(파티클 → 개수).
var _density: float = 1.0
var _amounts: Dictionary = {}


func _ready() -> void:
	one_shot = true
	emitting = false
	finished.connect(_on_finished)


## at(월드)에서 direction 쪽으로 터진다. ZERO면 사방. size = 크기 배율(큰 적은 크게), density = 파티클 개수 배율.
func play(at: Vector2, direction: Vector2, tint: Color, size: float, density: float = 1.0) -> void:
	_set_density(density)
	global_position = at
	rotation = direction.angle() if direction != Vector2.ZERO else 0.0
	scale = Vector2.ONE * size
	color = tint
	restart()
	for child in get_children():
		if child.has_method("restart"):
			child.restart()


## 풀에서 다시 쓰므로 늘 원래 개수를 기준으로 바꾼다. 같은 값이면 건드리지 않는다.
func _set_density(density: float) -> void:
	if is_equal_approx(density, _density):
		return
	_density = density
	if _amounts.is_empty():
		_amounts[self] = amount
		for child in get_children():
			if child is CPUParticles2D:
				_amounts[child] = child.amount
	for p: CPUParticles2D in _amounts:
		p.amount = maxi(1, roundi(_amounts[p] * density))
	for child in get_children():
		if child.has_method("set_density"):
			child.set_density(density)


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
