extends RefCounted
# 책임: 적 몸(Body, Polygon2D)에 입체감을 더한다. 꼭짓점 색으로 왼쪽 위는 밝게·오른쪽 아래는 어둡게(그라데이션),
# 왼쪽 위 가장자리에 얇은 빛 선(Rim), 위쪽에 작은 반사 조각(Gloss). 모두 몸 재질을 써서 피격 번쩍임과 tint를 같이 받는다.
# 몇 번 불러도 노드는 하나씩만 둔다(적은 만들 때 한 번, 플레이어는 옷·머리가 바뀔 때마다). 속성 얼굴·장식(EnemyStyle)은 이 위에 겹쳐진다.

const RIM: String = "Rim"
const SKIP_PARTS: Array[String] = ["Outline", "Rim", "Gloss", "Eye", "EyeL", "EyeR", "Pupil", "PupilL", "PupilR", "Shine", "ShineL", "ShineR", "Mouth", "FangL", "FangR", "Brow", "Crack", "Teeth", "Maw"]
const GLOSS: String = "Gloss"
## 빛이 오는 방향(왼쪽 위).
const LIGHT: Vector2 = Vector2(-0.6, -0.8)
## 몸 색에 곱하는 밝기: 빛 쪽 / 그늘 쪽.
const LIT: float = 1.22
const SHADE: float = 0.58
const RIM_WIDTH: float = 0.9
const RIM_COLOR: Color = Color(1, 1, 1, 0.6)
const GLOSS_COLOR: Color = Color(1, 1, 1, 0.3)


## 몸(poly)과 그 아래 큰 장식에 입체감을 칠하고, 빛 선(Rim)과 반사(Gloss)를 만들거나 갱신한다. 몇 번 불러도 노드는 하나씩만 둔다.
## 몸 모양·색이 바뀌면(플레이어 옷) 다시 부른다. gloss = false면 반사 조각은 안 만든다.
static func refresh(body: Node, gloss: bool = true) -> void:
	var poly: Polygon2D = body as Polygon2D
	if poly == null or poly.polygon.size() < 3:
		return
	var rect: Rect2 = _bounds(poly.polygon)
	poly.vertex_colors = shaded_colors(poly.polygon, poly.color, rect)
	_shade_parts(poly, rect)
	_set_rim(poly, rim_points(poly.polygon, rect))
	if gloss:
		_set_gloss(poly, gloss_points(rect))


static func _set_rim(poly: Polygon2D, points: PackedVector2Array) -> void:
	var line: Line2D = poly.get_node_or_null(RIM) as Line2D
	if line == null:
		line = Line2D.new()
		line.name = RIM
		line.width = RIM_WIDTH
		line.default_color = RIM_COLOR
		line.use_parent_material = true
		poly.add_child(line)
		poly.move_child(line, 1)
	line.points = points
	line.visible = points.size() >= 2


static func _set_gloss(poly: Polygon2D, points: PackedVector2Array) -> void:
	var spot: Polygon2D = poly.get_node_or_null(GLOSS) as Polygon2D
	if spot == null:
		spot = Polygon2D.new()
		spot.name = GLOSS
		spot.color = GLOSS_COLOR
		spot.use_parent_material = true
		poly.add_child(spot)
		poly.move_child(spot, 1)
	spot.polygon = points


## 몸이 아닌 묶음 노드(플레이어 머리) 아래 조각들을 rect 기준 빛으로 칠한다.
static func shade_children(parent: Node, rect: Rect2) -> void:
	_shade_parts(parent, rect)


## 몸에 붙은 큰 장식(뿔·왕관·갑옷 판 등)도 같은 빛(몸 기준)으로 칠한다. 얼굴 부분(눈·입·이빨·금 등)과 변환이 있는 조각은 건드리지 않는다.
static func _shade_parts(poly: Node, rect: Rect2) -> void:
	for child in poly.get_children():
		var part: Polygon2D = child as Polygon2D
		if part == null or not part.visible or part.name in SKIP_PARTS or part.polygon.size() < 3 or part.transform != Transform2D.IDENTITY:
			continue
		part.vertex_colors = shaded_colors(part.polygon, part.color, rect)


## 꼭짓점마다 몸 색 × 밝기(왼쪽 위 LIT → 오른쪽 아래 SHADE).
static func shaded_colors(points: PackedVector2Array, base: Color, rect: Rect2) -> PackedColorArray:
	var out: PackedColorArray = PackedColorArray()
	for p in points:
		var k: float = lerpf(LIT, SHADE, shade_amount(p, rect))
		out.append(Color(base.r * k, base.g * k, base.b * k, base.a))
	return out


## 0 = 가장 밝은 쪽(왼쪽 위), 1 = 가장 어두운 쪽(오른쪽 아래). 위아래를 더 크게 본다.
static func shade_amount(p: Vector2, rect: Rect2) -> float:
	var tx: float = clampf((p.x - rect.position.x) / maxf(rect.size.x, 0.001), 0.0, 1.0)
	var ty: float = clampf((p.y - rect.position.y) / maxf(rect.size.y, 0.001), 0.0, 1.0)
	return clampf(0.65 * ty + 0.35 * tx, 0.0, 1.0)


## 빛 쪽 가장자리의 이어진 꼭짓점들(조금 안쪽으로). 이어진 구간이 없으면 빈 배열.
static func rim_points(points: PackedVector2Array, rect: Rect2) -> PackedVector2Array:
	var n: int = points.size()
	var center: Vector2 = rect.get_center()
	var dir: Vector2 = LIGHT.normalized()
	var dots: PackedFloat32Array = PackedFloat32Array()
	var best: float = -INF
	for p in points:
		var d: float = (p - center).normalized().dot(dir) if p != center else 0.0
		dots.append(d)
		best = maxf(best, d)
	var limit: float = best * 0.6
	var flags: Array[bool] = []
	for d in dots:
		flags.append(d >= limit and d > 0.0)
	var start: int = -1
	for i in n:
		if flags[i] and not flags[(i + n - 1) % n]:
			start = i
			break
	if start < 0:
		return PackedVector2Array()
	var out: PackedVector2Array = PackedVector2Array()
	var i: int = start
	while flags[i % n] and out.size() < n:
		var p: Vector2 = points[i % n]
		out.append(p - (p - center).normalized() * 0.6)
		i += 1
	return out


## 위쪽 왼쪽의 작은 타원형 반사 조각.
static func gloss_points(rect: Rect2) -> PackedVector2Array:
	var c: Vector2 = rect.position + rect.size * Vector2(0.34, 0.24)
	var rx: float = rect.size.x * 0.16
	var ry: float = rect.size.y * 0.07
	var out: PackedVector2Array = PackedVector2Array()
	for i in 8:
		var a: float = TAU * i / 8.0
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(-0.5))
	return out


static func _bounds(points: PackedVector2Array) -> Rect2:
	var rect: Rect2 = Rect2(points[0], Vector2.ZERO)
	for p in points:
		rect = rect.expand(p)
	return rect
