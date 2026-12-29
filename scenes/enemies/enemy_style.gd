class_name EnemyStyle
extends RefCounted
# 책임: 적 몸(Body) 얼굴·장식을 속성에 맞게 바꾼다. 불·번개·땅 = 사나운 얼굴 + 장식, 물·바람 = 동글동글 귀여운 얼굴. 속성 없는 적은 씬 그대로.
# 풀에서 다시 꺼낼 때마다 apply()를 부른다. 바꾼 부분의 원래 모양을 기억해 두었다가 되돌린다. 모든 도형이 몸 재질을 써서 피격 번쩍임을 같이 받는다.

const FACE_PARTS: Array[String] = ["Mouth", "FangL", "FangR", "Brow", "Shine", "Crack", "HornL", "HornR", "BrowL", "BrowR"]
const EYE_PARTS: Array[String] = ["Eye", "EyeL", "EyeR", "Pupil", "PupilL", "PupilR", "Shine", "ShineL", "ShineR"]
const CUTE: Array[StringName] = [&"water", &"wind"]
const FIERCE: Array[StringName] = [&"fire", &"lightning", &"earth", &"poison"]
const STYLE_NODE: String = "Style"

## 장식 크기 배율, 후광 반지름·진하기. 화면이 작아(640×360) 장식이 작으면 안 보이므로 크게 잡는다.
static var decor_scale: float = 1.4
static var aura_radius: float = 11.5
static var aura_alpha: float = 0.28

var _body: Node2D
var _saved: Dictionary = {}
var _groups: Dictionary = {}


func _init(body: Node2D) -> void:
	_body = body


## element에 맞는 얼굴·장식으로. 속성이 없거나 모르는 값이면 씬 원래 모습.
func apply(element: StringName) -> void:
	_restore()
	for key in _groups:
		(_groups[key] as Node2D).visible = key == element
	if element in CUTE:
		if _can_be_cute():
			_make_cute()
	elif element in FIERCE:
		# 장식에 눈썹이 있으므로 원래 눈썹은 숨긴다(두 겹 방지).
		for part_name in ["BrowL", "BrowR"]:
			if _part(part_name) != null:
				_part(part_name).visible = false
	else:
		return
	if not _groups.has(element):
		_groups[element] = _build_decor(element)
	(_groups[element] as Node2D).visible = true


## 눈동자가 있어야 동글동글한 눈을 만들 수 있다. 빛나는 눈만 있는 몸(갑옷·짐승 보스)은 원래 얼굴을 지킨다.
func _can_be_cute() -> bool:
	return _part("Pupil") != null or _part("PupilL") != null


func _part(part_name: String) -> Polygon2D:
	var node: Node = _body.get_node_or_null("Eyes/" + part_name)
	if node == null:
		node = _body.get_node_or_null(part_name)
	return node as Polygon2D


## 처음 건드릴 때 원래 모양을 기억하고, 매번 그 모양으로 되돌린다.
func _restore() -> void:
	for part_name in FACE_PARTS + EYE_PARTS:
		var p: Polygon2D = _part(part_name)
		if p == null:
			continue
		if not _saved.has(part_name):
			_saved[part_name] = [p.polygon, p.color]
		p.polygon = _saved[part_name][0]
		p.color = _saved[part_name][1]
		p.visible = true


func _make_cute() -> void:
	for part_name in ["Mouth", "FangL", "FangR", "Brow", "Crack", "HornL", "HornR"]:
		var p: Polygon2D = _part(part_name)
		if p != null:
			p.visible = false
	if _part("EyeL") != null:
		var scar: Polygon2D = _body.get_node_or_null("Shine") as Polygon2D
		if scar != null:
			scar.visible = false
		for side in [-1.0, 1.0]:
			var suffix: String = "L" if side < 0.0 else "R"
			_shape(_part("Eye" + suffix), _circle(Vector2(side * 3.0, -0.6), 3.0), Color.WHITE)
			_shape(_part("Pupil" + suffix), _circle(Vector2(side * 3.0, -0.2), 1.8), Color(0.08, 0.08, 0.14))
			_shape(_part("Shine" + suffix), _circle(Vector2(side * 3.0 - 0.8, -1.4), 0.75), Color.WHITE)
	elif _part("Eye") != null:
		_shape(_part("Eye"), _circle(Vector2.ZERO, 4.2), Color.WHITE)
		_shape(_part("Pupil"), _circle(Vector2(0, 0.4), 2.4), Color(0.08, 0.08, 0.14))
		_shape(_part("Shine"), _circle(Vector2(-1.2, -1.2), 1.0), Color.WHITE)
	var mouth: Polygon2D = _part("Mouth")
	if mouth != null:
		mouth.visible = true
		mouth.polygon = PackedVector2Array([Vector2(-1.8, 3.6), Vector2(1.8, 3.6), Vector2(1.0, 5.0), Vector2(0, 5.4), Vector2(-1.0, 5.0)])
		mouth.color = Color(0.2, 0.08, 0.12)


func _shape(p: Polygon2D, polygon: PackedVector2Array, color: Color) -> void:
	if p != null:
		p.polygon = polygon
		p.color = color


func _build_decor(element: StringName) -> Node2D:
	var group: Node2D = Node2D.new()
	group.name = STYLE_NODE + String(element)
	group.use_parent_material = true
	group.scale = Vector2.ONE * decor_scale
	var eyes: Node = _body.get_node_or_null("Eyes")
	_body.add_child(group)
	if eyes != null:
		_body.move_child(group, eyes.get_index())
	# 은은한 속성 후광: 몸 뒤에 같은 색(몸 색이 곱해짐)의 반투명 원. 작은 화면에서도 속성이 보이게.
	var aura: Polygon2D = Polygon2D.new()
	aura.use_parent_material = true
	aura.show_behind_parent = true
	aura.polygon = _circle(Vector2.ZERO, aura_radius, 16)
	aura.color = Color(1, 1, 1, aura_alpha)
	group.add_child(aura)
	match element:
		&"fire":
			_add(group, [Vector2(-5, -6.2), Vector2(-3.2, -12), Vector2(-1.4, -7)], Color(1.0, 0.6, 0.2))
			_add(group, [Vector2(-2.5, -6.8), Vector2(0, -15), Vector2(2.5, -6.8)], Color(1.0, 0.85, 0.3))
			_add(group, [Vector2(1.4, -7), Vector2(3.2, -12), Vector2(5, -6.2)], Color(1.0, 0.6, 0.2))
			_add(group, [Vector2(-6.4, -5.6), Vector2(-0.8, -2.4), Vector2(-0.8, -4.0), Vector2(-5.6, -7.0)], Color(0.2, 0.03, 0.02))
			_add(group, [Vector2(6.4, -5.6), Vector2(5.6, -7.0), Vector2(0.8, -4.0), Vector2(0.8, -2.4)], Color(0.2, 0.03, 0.02))
		&"lightning":
			_add(group, [Vector2(-1, -7), Vector2(2.5, -11), Vector2(0.5, -11), Vector2(3.5, -15.5), Vector2(-2.5, -10), Vector2(-0.2, -10)], Color(1.0, 0.95, 0.5))
			_add(group, [Vector2(-6.4, -5.2), Vector2(-0.8, -2.4), Vector2(-1.2, -4.2), Vector2(-5.4, -6.4)], Color(0.2, 0.15, 0.02))
			_add(group, [Vector2(6.4, -5.2), Vector2(5.4, -6.4), Vector2(1.2, -4.2), Vector2(0.8, -2.4)], Color(0.2, 0.15, 0.02))
		&"earth":
			_add(group, [Vector2(-5.5, -6), Vector2(-4.5, -9.5), Vector2(-1.5, -9.5), Vector2(-1, -6.5)], Color(0.75, 0.7, 0.62))
			_add(group, [Vector2(0.5, -7), Vector2(1.5, -11.5), Vector2(4.5, -10.5), Vector2(5, -6.5)], Color(0.62, 0.58, 0.5))
			_add(group, [Vector2(-6.4, -5.6), Vector2(-0.8, -2.8), Vector2(-0.8, -4.2), Vector2(-5.8, -7.0)], Color(0.18, 0.12, 0.06))
			_add(group, [Vector2(6.4, -5.6), Vector2(5.8, -7.0), Vector2(0.8, -4.2), Vector2(0.8, -2.8)], Color(0.18, 0.12, 0.06))
		&"poison":
			# 머리 위 독 방울과 얼굴 옆으로 흘러내리는 독 줄기, 사나운 눈썹.
			_add(group, [Vector2(0, -14.5), Vector2(2.4, -10), Vector2(2.6, -8.2), Vector2(1.2, -6.8), Vector2(-1.2, -6.8), Vector2(-2.6, -8.2), Vector2(-2.4, -10)], Color(0.7, 1.0, 0.3))
			_add(group, _circle(Vector2(-5.5, -8), 1.4), Color(0.55, 0.95, 0.35))
			_add(group, _circle(Vector2(5.5, -9.5), 1.0), Color(0.55, 0.95, 0.35))
			_add(group, [Vector2(-6.4, -5.4), Vector2(-0.8, -2.6), Vector2(-0.8, -4.2), Vector2(-5.6, -6.8)], Color(0.1, 0.2, 0.04))
			_add(group, [Vector2(6.4, -5.4), Vector2(5.6, -6.8), Vector2(0.8, -4.2), Vector2(0.8, -2.6)], Color(0.1, 0.2, 0.04))
		&"water":
			_add(group, [Vector2(0, -14.5), Vector2(2.4, -10), Vector2(2.6, -8.2), Vector2(1.2, -6.8), Vector2(-1.2, -6.8), Vector2(-2.6, -8.2), Vector2(-2.4, -10)], Color(0.85, 0.97, 1.0))
			if _can_be_cute():
				_add(group, _circle(Vector2(-5.2, 2.8), 1.6), Color(1.0, 0.6, 0.75, 0.7))
				_add(group, _circle(Vector2(5.2, 2.8), 1.6), Color(1.0, 0.6, 0.75, 0.7))
		&"wind":
			_add(group, [Vector2(0, -7), Vector2(-5, -12.5), Vector2(-6.5, -9), Vector2(-3, -7)], Color(0.75, 1.0, 0.65))
			_add(group, [Vector2(0.5, -7), Vector2(5.5, -13), Vector2(6.8, -9.5), Vector2(3, -7)], Color(0.6, 0.95, 0.55))
			if _can_be_cute():
				_add(group, _circle(Vector2(-5.2, 2.8), 1.6), Color(1.0, 0.7, 0.8, 0.7))
				_add(group, _circle(Vector2(5.2, 2.8), 1.6), Color(1.0, 0.7, 0.8, 0.7))
	return group


func _add(parent: Node2D, points: Array, color: Color) -> void:
	var p: Polygon2D = Polygon2D.new()
	p.use_parent_material = true
	p.polygon = PackedVector2Array(points)
	p.color = color
	parent.add_child(p)


static func _circle(center: Vector2, radius: float, segments: int = 10) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i in segments:
		out.append(center + Vector2.from_angle(TAU * i / segments) * radius)
	return out
