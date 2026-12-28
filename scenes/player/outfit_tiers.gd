class_name OutfitTiers
extends Node
# 책임: 무기 강화 단계(LevelTiers)에 따라 캐릭터에 장식을 더한다. 새 그림 없이 Line2D·Polygon2D·CPUParticles2D·Tween만 쓴다.
# 1단계 = 망토 밑단 빛줄, 2 = 모자 끝 보석, 3 = 안감 빛(숨쉬기), 4 = 몸 주변 기운 입자, 5 = 몸 테두리 빛과 큰 보석, 6(12강) = 기운 늘어남 + 발밑에 도는 마법진, 7(15강) = 뒤 후광, 8(18강) = 후광을 도는 보석 넷, 9(20강) = 빛 날개.
# 모양은 입은 옷(PlayerOutfit)에서 읽으므로 옷을 입힌 뒤에 apply를 부른다.

## 몸(Visual/Body)과 그 부모(Visual). Player 씬에서 연결한다.
@export var body: Polygon2D
@export var visual: Node2D

@export_group("Look")
@export var hem_min_y: float = 4.0
@export var hem_width: float = 2.2
@export var rim_width: float = 2.4
@export var rim_alpha: float = 0.8
@export var gem_size: float = 2.2
@export var gem_big_scale: float = 1.6
@export var lining_alpha: float = 0.45
@export var motes_amount: int = 14
@export var motes_more_amount: int = 28
@export var mote_lifetime: float = 1.1
@export var halo_radius: float = 15.0
@export var halo_width: float = 1.8
@export var halo_fill_alpha: float = 0.18
## 발밑 마법진(12강)의 반지름·선 굵기·한 바퀴 시간(초)과 눕힌 정도.
@export var sigil_radius: float = 17.0
@export var sigil_width: float = 1.4
@export var sigil_time: float = 8.0
@export var sigil_flat: float = 0.42
@export var sigil_y: float = 9.0
## 후광을 도는 보석(18강)의 크기와 한 바퀴 시간(초), 빛 날개(20강)의 진하기.
@export var orbit_gem_size: float = 2.4
@export var orbit_time: float = 5.0
@export var wing_alpha: float = 0.55
@export var pulse_time: float = 0.8
@export var pulse_min: float = 0.55

@export_group("Tint")
## 단계마다 옷·모자 색이 무기 빛 색 쪽으로 가는 비율(7단계에서 단계수 × 이 값). 금빛으로만 덮이지 않게 무기 빛 색을 쓴다.
@export_range(0.0, 0.1) var tint_per_step: float = 0.035
## 보석·후광에 섞는 금빛과 섞는 비율(5단계부터 보석, 7단계 후광).
@export var accent_color: Color = Color(1, 0.85, 0.3)
@export_range(0.0, 1.0) var accent_mix: float = 0.5

var _hem: Line2D
var _gem: Polygon2D
var _lining: Polygon2D
var _rim: Line2D
var _motes: CPUParticles2D
var _halo: Line2D
var _halo_fill: Polygon2D
var _sigil: Node2D
var _sigil_turn: Node2D
var _orbit: Node2D
var _wings: Node2D
var _pulse: Tween
var _spin: Tween
var _sigil_spin: Tween

## 오른쪽 날개 깃 세 장(왼쪽은 뒤집어 쓴다).
const FEATHERS: Array[PackedVector2Array] = [
	[Vector2(4, -1), Vector2(12, -13), Vector2(23, -18), Vector2(19, -8), Vector2(10, 0)],
	[Vector2(5, 0), Vector2(15, -7), Vector2(23, -7), Vector2(17, 1), Vector2(9, 3)],
	[Vector2(5, 2), Vector2(14, 1), Vector2(19, 4), Vector2(13, 7), Vector2(7, 5)],
]


## 씬 밖(메뉴 무대의 복제 전)에서도 쓸 수 있게 처음 apply 때 만든다.
func _build() -> void:
	if _hem != null:
		return
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# 옷 도형 앞에 그려 몸 번쩍임(parent 재질)과 같이 움직이게 한다.
	_hem = _make_line(body, false)
	_hem.width = hem_width
	_gem = Polygon2D.new()
	_gem.use_parent_material = true
	body.add_child(_gem)
	_lining = Polygon2D.new()
	_lining.material = add
	body.add_child(_lining)
	# 몸 테두리 빛은 몸 뒤에 깔려 바깥 빛처럼 보인다.
	_rim = _make_line(body, true)
	_rim.closed = true
	_rim.width = rim_width
	_rim.show_behind_parent = true
	_motes = CPUParticles2D.new()
	_motes.material = add
	_motes.local_coords = false
	_motes.lifetime = mote_lifetime
	_motes.direction = Vector2(0, -1)
	_motes.spread = 25.0
	_motes.gravity = Vector2.ZERO
	_motes.initial_velocity_min = 6.0
	_motes.initial_velocity_max = 14.0
	_motes.scale_amount_min = 1.2
	_motes.scale_amount_max = 2.4
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(7, 6)
	_motes.emitting = false
	visual.add_child(_motes)
	_halo = Line2D.new()
	_halo.width = halo_width
	_halo.closed = true
	_halo.material = add
	_halo_fill = Polygon2D.new()
	_halo_fill.material = add
	var ring: PackedVector2Array = PackedVector2Array()
	for i in 32:
		ring.append(Vector2.from_angle(TAU * i / 32.0) * halo_radius)
	_halo.points = ring
	_halo_fill.polygon = ring
	# 후광은 몸 뒤(그림자 다음)에 둔다.
	visual.add_child(_halo_fill)
	visual.add_child(_halo)
	visual.move_child(_halo_fill, 1)
	visual.move_child(_halo, 2)
	_wings = Node2D.new()
	_orbit = Node2D.new()
	for side in [-1.0, 1.0]:
		for feather in FEATHERS:
			var part: Polygon2D = _glow_part(_wings, feather, add)
			part.scale.x = side
	for i in 4:
		_glow_part(_orbit, _diamond(orbit_gem_size), add).position = Vector2.from_angle(TAU * i / 4.0) * halo_radius
	# 마법진: 눕힌 부모 안에서 돌아야 바닥에 놓인 것처럼 보인다.
	_sigil = Node2D.new()
	_sigil.position = Vector2(0, sigil_y)
	_sigil.scale = Vector2(1, sigil_flat)
	_sigil_turn = Node2D.new()
	_sigil.add_child(_sigil_turn)
	for shape: Array in [[32, 1.0, 0.0], [32, 0.78, 0.0], [3, 0.78, 0.0], [3, 0.78, PI / 3.0]]:
		var edge: Line2D = Line2D.new()
		edge.width = sigil_width
		edge.closed = true
		edge.material = add
		for i in int(shape[0]):
			edge.add_point(Vector2.from_angle(TAU * i / shape[0] + shape[2]) * sigil_radius * shape[1])
		_sigil_turn.add_child(edge)
	for node: Node2D in [_orbit, _wings, _sigil]:
		visual.add_child(node)
		visual.move_child(node, 1)
	_hide_all()


func _glow_part(parent: Node2D, points: PackedVector2Array, material: Material) -> Polygon2D:
	var part: Polygon2D = Polygon2D.new()
	part.polygon = points
	part.material = material
	parent.add_child(part)
	return part


func _make_line(parent: Node, behind: bool) -> Line2D:
	var line: Line2D = Line2D.new()
	line.use_parent_material = not behind
	parent.add_child(line)
	return line


## 입은 옷(outfit)의 모양과 강화 레벨(level)에 맞춰 장식을 켜고 끈다. 0단계면 모두 끈다.
func apply(level: int, outfit: OutfitData) -> void:
	_build()
	_hide_all()
	var steps: int = LevelTiers.step(level)
	if steps <= 0:
		return
	var glow: Color = outfit.glow() if outfit != null else Color.WHITE
	var bright: Color = glow.lightened(0.35)
	var accent: Color = glow.lerp(accent_color, accent_mix)
	_tint_outfit(bright, steps * tint_per_step)
	_hem.points = _hem_points()
	_hem.default_color = bright
	_hem.visible = true
	if steps >= 2:
		var tip: Vector2 = _hat_tip()
		_gem.position = tip
		_gem.polygon = _diamond(gem_size)
		_gem.color = accent if steps >= 5 else bright
		_gem.scale = Vector2.ONE * (gem_big_scale if steps >= 5 else 1.0)
		_gem.visible = true
	if steps >= 3:
		_lining.polygon = (body.get_node("Cloak") as Polygon2D).polygon
		_lining.color = Color(glow, lining_alpha)
		_lining.visible = true
	if steps >= 4:
		_motes.color = bright
		_motes.amount = motes_more_amount if steps >= 6 else motes_amount
		_motes.emitting = true
	if steps >= 5:
		_rim.points = body.polygon
		_rim.default_color = Color(glow, rim_alpha)
		_rim.visible = true
	if steps >= 6:
		_sigil.visible = true
		_sigil.modulate = accent
		if is_inside_tree():
			_sigil_spin = create_tween().set_loops()
			_sigil_spin.tween_property(_sigil_turn, "rotation", TAU, sigil_time).from(0.0)
	if steps >= 7:
		_halo.default_color = Color(accent, 0.6)
		_halo_fill.color = Color(accent, halo_fill_alpha)
		_halo.visible = true
		_halo_fill.visible = true
	if steps >= 8:
		_orbit.visible = true
		_orbit.modulate = accent.lightened(0.3)
		if is_inside_tree():
			_spin = create_tween().set_loops()
			_spin.tween_property(_orbit, "rotation", TAU, orbit_time).from(0.0)
	if steps >= 9:
		_wings.visible = true
		_wings.modulate = Color(accent, wing_alpha)
	if steps >= 3 and is_inside_tree():
		_start_pulse()


## 옷(몸·안감·모자)을 color 쪽으로 amount만큼 물들인다. PlayerOutfit.apply가 옷 색을 처음으로 되돌린 뒤에 부른다.
func _tint_outfit(color: Color, amount: float) -> void:
	for node: Polygon2D in [body, body.get_node("Cloak"), body.get_node("Head/HoodTip"), body.get_node("Head/HoodRim")]:
		node.color = node.color.lerp(color, amount)


func _hide_all() -> void:
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	for tween: Tween in [_spin, _sigil_spin]:
		if tween != null and tween.is_valid():
			tween.kill()
	for node: CanvasItem in [_hem, _gem, _lining, _rim, _halo, _halo_fill, _orbit, _wings, _sigil]:
		node.visible = false
		node.modulate.a = 1.0
	_motes.emitting = false


## 보석·안감 빛·후광이 천천히 밝아졌다 어두워진다.
func _start_pulse() -> void:
	_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	for node: CanvasItem in [_gem, _lining, _halo, _halo_fill]:
		_pulse.parallel().tween_property(node, "modulate:a", pulse_min, pulse_time).from(1.0)
	_pulse.chain()
	for node: CanvasItem in [_gem, _lining, _halo, _halo_fill]:
		_pulse.parallel().tween_property(node, "modulate:a", 1.0, pulse_time)


## 몸 윤곽 아래쪽(밑단) 점을 왼쪽에서 오른쪽으로.
func _hem_points() -> PackedVector2Array:
	var low: Array[Vector2] = []
	for p in body.polygon:
		if p.y >= hem_min_y:
			low.append(p)
	low.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return PackedVector2Array(low)


## 모자 도형에서 가장 높은 점.
func _hat_tip() -> Vector2:
	# 머리쓰개로 기본 모자를 벗었으면 정수리 위.
	if not (body.get_node("Head/HoodTip") as CanvasItem).visible:
		return (body.get_node("Head") as Node2D).transform * Vector2(0, -6.2)
	var tip: Vector2 = Vector2.ZERO
	for p in (body.get_node("Head/HoodTip") as Polygon2D).polygon:
		if p.y < tip.y:
			tip = p
	# 머리는 몸 위로 올라가 있으니 몸 좌표로 바꿔 돌려준다.
	return (body.get_node("Head") as Node2D).transform * tip


func _diamond(size: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, -size), Vector2(size, 0), Vector2(0, size), Vector2(-size, 0)])
