class_name SkillRain
extends Node2D
# 책임: 떨어지는 공격(RAIN)의 낙하 표시·시간 관리와, 콤보 강화 때 몸에서 퍼지는 빛 고리. 노드 하나가 모든 표시를 _draw로 그린다(개수가 늘어도 노드는 하나).
# 판정은 SkillCaster가 한다(떨어지는 순간 on_impact를 부른다). 월드 좌표로 그리려고 top_level.

## 낙하 표시: 떨어지기 전 그림자 원이 커지고 돌이 내려오며, 터진 뒤 충격 원이 퍼진다.
@export var impact_flash_time: float = 0.25
@export var fall_height: float = 70.0
@export var rock_radius: float = 4.0
@export var arrow_length: float = 26.0
@export var ring_time: float = 0.3
@export var ring_start: float = 10.0
@export var ring_end: float = 34.0

## 낙하할 수 있는 영역과 자리 판정(방 모양). Arena가 넣는다.
var bounds: Rect2 = Rect2(24, 24, 592, 312)
var inside: Callable = Callable()
var _marks: Array[Dictionary] = []
var _rings: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	z_index = 5


## 스킬의 낙하를 count개 놓는다: 커서 쪽(rain_range 안)을 중심으로 첫 번째, 나머지는 주변에 흩어서. 하나씩 rain_interval 간격으로 떨어진다.
func cast(skill: SkillData, from: Vector2, target: Vector2, count: int, radius: float, on_impact: Callable) -> void:
	var center: Vector2 = _clamp(from + (target - from).limit_length(skill.rain_range))
	for i in count:
		var pos: Vector2 = center if i == 0 else _scatter(center, skill.rain_scatter)
		drop(pos, radius, skill.rain_delay + i * skill.rain_interval, skill.color(), on_impact, skill.rain_arrow)


func _clamp(p: Vector2) -> Vector2:
	return p.clamp(bounds.position, bounds.end)


func _scatter(center: Vector2, spread: float) -> Vector2:
	for t in 6:
		var p: Vector2 = _clamp(center + Vector2.from_angle(randf() * TAU) * randf_range(spread * 0.3, spread))
		if not inside.is_valid() or inside.call(p):
			return p
	return center


## 낙하 하나를 예약한다. delay초 뒤 on_impact(pos)를 부르고 충격 표시를 낸다.
func drop(pos: Vector2, radius: float, delay: float, color: Color, on_impact: Callable, arrow: bool = false) -> void:
	_marks.append({"pos": pos, "radius": radius, "delay": delay, "left": delay, "color": color, "arrow": arrow, "hit": false, "age": 0.0, "on_impact": on_impact})
	set_physics_process(true)


## 콤보 강화로 쓸 때 at에서 level(1~)단계 빛 고리를 낸다(단계가 높을수록 겹겹이).
func ring(at: Vector2, color: Color, level: int) -> void:
	for i in maxi(1, level):
		_rings.append({"pos": at, "color": color, "age": -0.07 * i})
	set_physics_process(true)


## 진행 중인 낙하를 모두 지운다(방이 바뀔 때).
func clear() -> void:
	_marks.clear()
	_rings.clear()
	queue_redraw()


func _physics_process(delta: float) -> void:
	for mark in _marks:
		if not mark["hit"]:
			mark["left"] -= delta
			if mark["left"] <= 0.0:
				mark["hit"] = true
				(mark["on_impact"] as Callable).call(mark["pos"])
		else:
			mark["age"] += delta
	for r in _rings:
		r["age"] += delta
	_marks = _marks.filter(func(m: Dictionary) -> bool: return not m["hit"] or m["age"] < impact_flash_time)
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r["age"] < ring_time)
	queue_redraw()
	if _marks.is_empty() and _rings.is_empty():
		set_physics_process(false)


## 아래로 향한 화살: 촉이 tip, 위로 깃. 
func _draw_arrow(tip: Vector2, color: Color) -> void:
	var c: Color = color.lightened(0.45)
	draw_line(tip, tip + Vector2(0.0, -arrow_length), c, 2.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-4.0, -8.0), tip + Vector2(4.0, -8.0)]), c)
	var tail: Vector2 = tip + Vector2(0.0, -arrow_length)
	draw_line(tail, tail + Vector2(-3.0, -5.0), Color(color, 0.8), 1.5)
	draw_line(tail, tail + Vector2(3.0, -5.0), Color(color, 0.8), 1.5)


func _draw() -> void:
	for mark in _marks:
		var color: Color = mark["color"]
		var pos: Vector2 = mark["pos"]
		var radius: float = mark["radius"]
		if not mark["hit"]:
			var p: float = 1.0 - mark["left"] / maxf(mark["delay"], 0.001)
			draw_circle(pos, radius * (0.35 + 0.65 * p), Color(color, 0.12 + 0.28 * p))
			draw_arc(pos, radius, 0.0, TAU, 28, Color(color, 0.35 + 0.5 * p), 1.5)
			var rock: Vector2 = pos + Vector2(0.0, -(1.0 - p) * fall_height)
			if mark["arrow"]:
				_draw_arrow(rock, color)
			else:
				draw_circle(rock, rock_radius + 2.0 * p, color.lightened(0.3))
				draw_line(rock, rock + Vector2(0.0, -10.0 * (1.0 - p)), Color(color, 0.6), 2.0)
		else:
			var t: float = clampf(mark["age"] / impact_flash_time, 0.0, 1.0)
			if mark["arrow"]:
				_draw_arrow(pos, Color(color, 1.0 - t))
			else:
				draw_circle(pos, radius * (0.7 + 0.5 * t), Color(color.lightened(0.4), (1.0 - t) * 0.7))
			draw_arc(pos, radius * (0.9 + 0.7 * t), 0.0, TAU, 28, Color(1, 1, 1, (1.0 - t) * 0.9), 2.0)
	for r in _rings:
		if r["age"] < 0.0:
			continue
		var t: float = r["age"] / ring_time
		draw_arc(r["pos"], lerpf(ring_start, ring_end, t), 0.0, TAU, 24, Color((r["color"] as Color).lightened(0.5), 1.0 - t), 2.0)
