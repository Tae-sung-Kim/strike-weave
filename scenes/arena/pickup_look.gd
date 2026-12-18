class_name PickupLook
extends RefCounted
# 책임: 바닥 아이템(Pickup)의 겉모습. 종류마다 다른 도형(룬 = 길쭉한 수정, 스킬 조각 = 구슬 + 별 표식, 장신구 = 보석 반지)과
# 보스 전리품의 특별 연출(금빛 후광·빛기둥·도는 빛살·반짝이, 주울 때 금빛 고리)을 코드 도형으로 만든다. 그림 파일은 쓰지 않는다.

enum Kind { RUNE, SKILL, ACCESSORY }

const TROPHY_GOLD: Color = Color(1.0, 0.82, 0.35)
const OUTLINE: Color = Color(0, 0, 0, 0.9)


## gem(Polygon2D, 자식 Outline Line2D·Shine Polygon2D)을 종류에 맞는 모양으로 바꾼다.
static func shape(gem: Polygon2D, kind: Kind) -> void:
	var outline: Line2D = gem.get_node("Outline")
	var shine: Polygon2D = gem.get_node("Shine")
	gem.rotation = 0.0
	match kind:
		Kind.RUNE:
			# 길쭉한 육각 수정 + 가운데 세로 결.
			gem.polygon = PackedVector2Array([Vector2(0, -7), Vector2(3.5, -2.5), Vector2(3.5, 2.5), Vector2(0, 7), Vector2(-3.5, 2.5), Vector2(-3.5, -2.5)])
			shine.polygon = PackedVector2Array([Vector2(-0.5, -5.5), Vector2(-2.5, -2), Vector2(-2.5, 1.5), Vector2(-0.5, -1)])
			_add_line(gem, "Facet", PackedVector2Array([Vector2(0, -6), Vector2(0, 6)]), Color(1, 1, 1, 0.35), 0.8)
		Kind.SKILL:
			# 둥근 구슬 + 가운데 흰 네 꼭지 별(스킬 표식).
			gem.polygon = _circle(Vector2.ZERO, 5.0, 16)
			shine.polygon = _circle(Vector2(-1.8, -2.0), 1.4, 8)
			var mark: Polygon2D = Polygon2D.new()
			mark.name = "Mark"
			mark.color = Color(1, 1, 1, 0.85)
			mark.polygon = PackedVector2Array([Vector2(0, -3), Vector2(0.8, -0.8), Vector2(3, 0), Vector2(0.8, 0.8), Vector2(0, 3), Vector2(-0.8, 0.8), Vector2(-3, 0), Vector2(-0.8, -0.8)])
			gem.add_child(mark)
		Kind.ACCESSORY:
			# 반지: 테두리 고리 + 위에 박힌 작은 보석(보석이 gem 색).
			var band: Line2D = _add_line(gem, "Band", _circle(Vector2(0, 2.0), 4.0, 14, true), gem.color.lightened(0.35), 1.8)
			gem.move_child(band, 0)
			var band_edge: Line2D = _add_line(gem, "BandEdge", _circle(Vector2(0, 2.0), 4.0, 14, true), OUTLINE, 3.2)
			gem.move_child(band_edge, 0)
			gem.polygon = PackedVector2Array([Vector2(0, -6.5), Vector2(2.5, -3.5), Vector2(0, -1), Vector2(-2.5, -3.5)])
			shine.polygon = PackedVector2Array([Vector2(0, -5.5), Vector2(1, -4), Vector2(0, -3.2), Vector2(-1, -4)])
	var pts: PackedVector2Array = gem.polygon.duplicate()
	pts.append(pts[0])
	outline.points = pts


## 보스 전리품 연출을 visual 아래(아이템 뒤)에 붙인다(검은 테두리는 그대로 두어 후광 속에서도 모양이 보이게). 한 판에 몇 개뿐이라 풀 없이 만든다.
static func add_trophy_fx(visual: Node2D, gem: Polygon2D) -> void:
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var back: Node2D = Node2D.new()
	back.name = "TrophyFx"
	visual.add_child(back)
	visual.move_child(back, 0)
	# 빛기둥: 바닥에서 위로 옅어지는 금빛 띠(멀리서도 보인다).
	var pillar: Polygon2D = Polygon2D.new()
	pillar.material = add
	pillar.polygon = PackedVector2Array([Vector2(-3.5, 4), Vector2(3.5, 4), Vector2(1.5, -46), Vector2(-1.5, -46)])
	pillar.vertex_colors = PackedColorArray([Color(TROPHY_GOLD, 0.45), Color(TROPHY_GOLD, 0.45), Color(TROPHY_GOLD, 0.0), Color(TROPHY_GOLD, 0.0)])
	back.add_child(pillar)
	# 후광: 가운데가 밝고 바깥이 사라지는 원. 숨 쉬듯 커졌다 작아진다.
	var halo: Polygon2D = _glow(11.0, Color(TROPHY_GOLD, 0.55))
	halo.material = add
	back.add_child(halo)
	var pulse: Tween = halo.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(halo, "scale", Vector2.ONE * 1.25, 0.6).from(Vector2.ONE * 0.9)
	pulse.tween_property(halo, "scale", Vector2.ONE * 0.9, 0.6)
	# 도는 빛살 4줄.
	var rays: Polygon2D = Polygon2D.new()
	rays.material = add
	var ray_pts: PackedVector2Array = PackedVector2Array()
	var ray_cols: PackedColorArray = PackedColorArray()
	var polys: Array = []
	for i in 4:
		var a: float = TAU * i / 4.0
		var base: int = ray_pts.size()
		ray_pts.append(Vector2.ZERO)
		ray_pts.append(Vector2.from_angle(a - 0.12) * 15.0)
		ray_pts.append(Vector2.from_angle(a + 0.12) * 15.0)
		ray_cols.append(Color(TROPHY_GOLD, 0.5))
		ray_cols.append(Color(TROPHY_GOLD, 0.0))
		ray_cols.append(Color(TROPHY_GOLD, 0.0))
		polys.append(PackedInt32Array([base, base + 1, base + 2]))
	rays.polygon = ray_pts
	rays.vertex_colors = ray_cols
	rays.polygons = polys
	back.add_child(rays)
	var spin: Tween = rays.create_tween().set_loops()
	spin.tween_property(rays, "rotation", TAU, 4.0).from(0.0)
	# 위로 떠오르는 금빛 반짝이.
	var sparkle: CPUParticles2D = CPUParticles2D.new()
	sparkle.material = add
	sparkle.amount = 10
	sparkle.lifetime = 1.0
	sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 6.0
	sparkle.direction = Vector2.UP
	sparkle.spread = 25.0
	sparkle.gravity = Vector2.ZERO
	sparkle.initial_velocity_min = 8.0
	sparkle.initial_velocity_max = 18.0
	sparkle.scale_amount_min = 1.0
	sparkle.scale_amount_max = 2.0
	sparkle.color = TROPHY_GOLD
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	sparkle.color_ramp = fade
	visual.add_child(sparkle)


## 보스 전리품을 주웠다: 금빛 고리가 퍼지며 사라진다(node가 지워질 때 같이 사라진다).
static func burst(node: Node2D) -> void:
	var ring: Line2D = _add_line(node, "TrophyBurst", _circle(Vector2.ZERO, 6.0, 24, true), TROPHY_GOLD, 2.0)
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ring.material = add
	var t: Tween = ring.create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector2.ONE * 4.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(ring, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)


static func _add_line(parent: Node, line_name: String, points: PackedVector2Array, color: Color, width: float) -> Line2D:
	var line: Line2D = Line2D.new()
	line.name = line_name
	line.points = points
	line.default_color = color
	line.width = width
	parent.add_child(line)
	return line


static func _circle(center: Vector2, radius: float, count: int, closed: bool = false) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in count:
		pts.append(center + Vector2.from_angle(TAU * i / count) * radius)
	if closed:
		pts.append(pts[0])
	return pts


## 가운데 color, 바깥 투명인 원(삼각형 부채).
static func _glow(radius: float, color: Color) -> Polygon2D:
	var poly: Polygon2D = Polygon2D.new()
	var pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var cols: PackedColorArray = PackedColorArray([color])
	var tris: Array = []
	var n: int = 16
	for i in n:
		pts.append(Vector2.from_angle(TAU * i / n) * radius)
		cols.append(Color(color, 0.0))
		tris.append(PackedInt32Array([0, 1 + i, 1 + (i + 1) % n]))
	poly.polygon = pts
	poly.vertex_colors = cols
	poly.polygons = tris
	return poly
