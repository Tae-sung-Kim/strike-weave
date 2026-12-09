class_name KillBursts
extends Node2D
# 책임: 적이 죽은 자리에 화면을 움직이지 않는 처치 연출(커지는 빛 고리 + 방사 선 + 짧은 번쩍임)을 그린다(Events.enemy_died).
# 카메라 확대·슬로모 대신 쓰는 연출이라 멀미가 없다. 노드 하나가 모든 연출을 _draw로 그린다(Arena의 자식, 원점 (0, 0)).

@export var life_time: float = 0.35
@export var ring_start: float = 6.0
@export var ring_end: float = 26.0
@export var ring_width: float = 2.0
@export var streak_count: int = 8
## 번쩍임(속이 찬 원)이 남는 비율(수명 대비)과 크기.
@export var flash_fraction: float = 0.25
@export var flash_radius: float = 9.0
## 엘리트·보스는 visual_scale만큼 커진다. 이 값을 넘지 않게 자른다.
@export var max_scale: float = 2.5

var _bursts: Array[Dictionary] = []


func _ready() -> void:
	z_index = 4
	Events.enemy_died.connect(_on_enemy_died)


func _on_enemy_died(data: EnemyData, at: Vector2) -> void:
	_bursts.append({"pos": at, "color": data.tint.lightened(0.4), "scale": clampf(data.visual_scale, 1.0, max_scale), "age": 0.0})
	queue_redraw()


func _process(delta: float) -> void:
	if _bursts.is_empty():
		return
	for b in _bursts:
		b["age"] += delta
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b["age"] < life_time)
	queue_redraw()


func _draw() -> void:
	for b in _bursts:
		var t: float = b["age"] / life_time
		var pos: Vector2 = b["pos"]
		var color: Color = b["color"]
		var s: float = b["scale"]
		var ease_t: float = 1.0 - pow(1.0 - t, 2.0)
		var r: float = lerpf(ring_start, ring_end, ease_t) * s
		var alpha: float = 1.0 - t
		draw_arc(pos, r, 0.0, TAU, 24, Color(color, alpha), ring_width * alpha + 0.5)
		for i in streak_count:
			var a: float = TAU * i / streak_count
			var dir: Vector2 = Vector2.from_angle(a)
			draw_line(pos + dir * r * 0.55, pos + dir * r * 0.95, Color(1, 1, 1, alpha * 0.8), 1.5)
		if t < flash_fraction:
			draw_circle(pos, flash_radius * s * (1.0 - t / flash_fraction), Color(1, 1, 1, 0.8 * (1.0 - t / flash_fraction)))
