class_name PlayerOutfit
extends Node
# 책임: 장착한 무기의 옷(OutfitData)을 캐릭터 도형(Visual/Body 아래)에 입힌다. 새 그림 없이 도형 점·색만 바꾼다.
# 처음 모습(= 지팡이 마법사)을 기억해 두었다가 apply마다 되돌린 뒤 옷을 덮어쓴다. 노드 이름은 player.tscn과 맞춘다.

## 몸 도형(Visual/Body). Player 씬에서 연결한다.
@export var body: Polygon2D
## 무기를 쥔 손 도형(WeaponPivot/Hand/Grip). 장갑 색을 같이 칠한다. 없으면 빈손만.
@export var grip: Polygon2D

const Detail = preload("res://scenes/enemies/enemy_detail.gd")
const BodyLines = preload("res://scenes/player/body_lines.gd")
const Gear = preload("res://scenes/player/outfit_gear.gd")
## 머리 쪽 부위(도형을 머리 노드에 얹는다). 나머지(신발 등)는 몸에, 망토는 몸 뒤(OutfitGear)에.
const HEAD_SLOTS: Array[int] = [LookData.Slot.GENDER, LookData.Slot.HAIR, LookData.Slot.ACCESSORY, LookData.Slot.HEADGEAR, LookData.Slot.FACE]
## 옷 장식 조각의 평균 높이가 이보다 위면 머리 장식으로 본다(모자 띠 등).
const HEAD_PART_Y: float = -4.0
## 실루엣을 바꿀 때 어깨·옷자락으로 보는 높이.
const SHOULDER_Y: float = -3.0
const HEM_Y: float = 8.0
## 머리쓰개를 쓸 때 정수리를 덮는 머리카락 도형(얼굴 위), 머리 외형이 없을 때 색.
const HAIR_CAP: PackedVector2Array = [Vector2(-3.7, -1.6), Vector2(-3.9, -3.4), Vector2(-2.8, -4.9), Vector2(-1, -5.5), Vector2(1, -5.5), Vector2(2.8, -4.9), Vector2(3.9, -3.4), Vector2(3.7, -1.6), Vector2(2.6, -2.6), Vector2(-2.6, -2.6)]
const HAIR_DEFAULT: Color = Color(0.3, 0.2, 0.14)
## 기본 모자 밑단 높이. 이보다 위의 앞머리는 모자에 가려진다.
const HAT_EDGE_Y: float = -3.4
## 눈 가운데(오른쪽 눈 기준, 왼쪽은 x를 뒤집음).
const EYE_CENTER: Vector2 = Vector2(1.72, -0.78)

var _defaults: Dictionary = {}
var _extras: Array[Polygon2D] = []
var _fronts: Array[Polygon2D] = []
var _face: Node
var _head: Node2D
var _cap: Polygon2D


## 씬 밖(메뉴 무대의 복제 전)에서도 쓸 수 있게 처음 apply 때 만든다.
func _ensure_ready() -> void:
	if _face != null:
		return
	for node_name in [&"Cloak", &"Head/HoodRim", &"Head/HoodTip", &"Scarf", &"ScarfTail"]:
		_remember(body.get_node(String(node_name)) as Polygon2D)
	_remember(body)
	_remember(body.get_node("Outline") as Polygon2D)
	for node_name in ["OffHand", "FootL", "FootR"]:
		_remember(body.get_node(node_name) as Polygon2D)
	if grip != null:
		_remember(grip)
	_head = body.get_node("Head") as Node2D
	_face = _head.get_node("Face")
	# 머리쓰개가 기본 모자를 벗길 때 드러나는 정수리 머리카락.
	_cap = Polygon2D.new()
	_cap.name = "HairCap"
	_cap.use_parent_material = true
	_cap.polygon = HAIR_CAP
	_head.add_child(_cap)


func _remember(node: Polygon2D) -> void:
	_defaults[node] = {"polygon": node.polygon, "color": node.color}


## outfit(null이면 기본 옷)과 외형 부위 looks(성별·머리·장식, 비면 없음)를 입는다. 장식 노드는 모자란 만큼만 만들어 다시 쓴다.
func apply(outfit: OutfitData, looks: Array[LookData] = []) -> void:
	_ensure_ready()
	for node: Polygon2D in _defaults:
		node.polygon = _defaults[node]["polygon"]
		node.color = _defaults[node]["color"]
	var extra_polys: Array[PackedVector2Array] = []
	var extra_cols: PackedColorArray = PackedColorArray()
	var on_head: Array[bool] = []
	var bare: bool = looks.any(func(l: LookData) -> bool: return l.replaces_hat)
	# 외형(머리카락 등)을 맨 아래에 깔고 그 위에 옷 장식을 올린다.
	for look in looks:
		if look.slot == LookData.Slot.CLOAK:
			continue
		for i in look.extra_polygons.size():
			extra_polys.append(look.extra_polygons[i])
			extra_cols.append(look.extra_colors[i] if i < look.extra_colors.size() else Color.WHITE)
			on_head.append(HEAD_SLOTS.has(look.slot))
	var costume: LookData = LookSelect.worn_in(looks, LookData.Slot.OUTFIT)
	var costume_wear: OutfitData = costume.outfit if costume != null else null
	if outfit != null:
		for part in outfit.chain():
			_wear(part)
			for i in part.extra_polygons.size():
				# 머리쓰개를 쓰면 모자에 붙은 옷 장식(모자 띠 등)도 벗는다.
				# 의상을 입으면 무기 옷의 몸 장식(어깨 보호대·허리띠 등)은 벗는다.
				var on_top: bool = _is_head_part(part.extra_polygons[i])
				if (bare and on_top) or (costume_wear != null and not on_top):
					continue
				extra_polys.append(part.extra_polygons[i])
				extra_cols.append(part.extra_colors[i] if i < part.extra_colors.size() else Color.WHITE)
				on_head.append(_is_head_part(part.extra_polygons[i]))
	if costume_wear != null:
		_wear(costume_wear)
		extra_polys.append_array(costume_wear.extra_polygons)
		extra_cols.append_array(costume_wear.extra_colors)
		for i in costume_wear.extra_polygons.size():
			on_head.append(false)
	for look in looks:
		if look.shoulder_scale != 1.0 or look.hem_scale != 1.0:
			_reshape(look.shoulder_scale, look.hem_scale)
	_show_extras(extra_polys, extra_cols, on_head)
	_show_hat(not bare, looks)
	var hands: Array[Polygon2D] = [body.get_node("OffHand") as Polygon2D]
	if grip != null:
		hands.append(grip)
	Gear.dress(body, looks, hands, [body.get_node("FootL") as Polygon2D, body.get_node("FootR") as Polygon2D])
	_scale_eyes(looks)
	_show_fronts(looks, not bare)
	# 옷·머리가 바뀌었으니 입체감(그라데이션·빛 선)을 다시 칠한다.
	Detail.refresh(body, false)
	Detail.shade_children(_head, _head_rect())
	# 얼굴은 빛 그라데이션 없이 맑은 살색으로.
	for node_name in ["Face", "BlushL", "BlushR", "Mouth"]:
		(_head.get_node(node_name) as Polygon2D).vertex_colors = PackedColorArray()
	BodyLines.refresh(body)
	BodyLines.refresh(_head)


func _wear(part: OutfitData) -> void:
	_paint(body, part.body_polygon, part.robe_color)
	_paint(body.get_node("Outline") as Polygon2D, part.body_polygon, Color(0, 0, 0, 0))
	_paint(body.get_node("Cloak") as Polygon2D, part.lining_polygon, part.lining_color)
	_paint(_head.get_node("HoodRim") as Polygon2D, part.brim_polygon, part.brim_color)
	_paint(_head.get_node("HoodTip") as Polygon2D, part.hat_polygon, part.hat_color)
	_paint(body.get_node("Scarf") as Polygon2D, PackedVector2Array(), part.scarf_color)
	_paint(body.get_node("ScarfTail") as Polygon2D, PackedVector2Array(), part.scarf_color)


## 도형이 비어 있지 않으면 바꾸고, 색 알파가 0이 아니면 바꾼다.
func _paint(node: Polygon2D, polygon: PackedVector2Array, color: Color) -> void:
	if not polygon.is_empty():
		node.polygon = polygon
	if color.a > 0.0:
		node.color = color


func _show_extras(polys: Array[PackedVector2Array], colors: PackedColorArray, on_head: Array[bool]) -> void:
	while _extras.size() < polys.size():
		var extra: Polygon2D = Polygon2D.new()
		extra.use_parent_material = true
		_head.add_child(extra)
		_extras.append(extra)
	for i in _extras.size():
		_extras[i].visible = i < polys.size()
		if i < polys.size():
			# 머리카락·모자 장식은 머리 안 얼굴 밑, 몸 장식(허리띠·화살통)은 몸 위 머리 밑.
			var parent: Node = _head if on_head[i] else body
			if _extras[i].get_parent() != parent:
				_extras[i].reparent(parent, false)
			_place_before(_extras[i], _face if on_head[i] else _head)
			_extras[i].polygon = polys[i]
			_extras[i].color = colors[i]


## 기본 모자(후드 테·모자)를 보이거나 벗긴다. 벗기면 정수리에 머리카락 색 덮개를 얹는다.
func _show_hat(on: bool, looks: Array[LookData]) -> void:
	for node_name in ["HoodRim", "HoodTip"]:
		(_head.get_node(node_name) as CanvasItem).visible = on
	_cap.visible = not on
	if on:
		return
	_cap.color = HAIR_DEFAULT
	for look in looks:
		if look.slot == LookData.Slot.HAIR:
			_cap.color = look.front_colors[0] if not look.front_colors.is_empty() else (look.extra_colors[0] if not look.extra_colors.is_empty() else HAIR_DEFAULT)
	_place_before(_cap, _face)


## 모자 밑단(HAT_EDGE_Y) 위로 솟은 점을 밑단에 맞춘다. 통째로 위에 있으면 빈 도형.
func _under_hat(points: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var seen: bool = false
	for p in points:
		seen = seen or p.y > HAT_EDGE_Y
		out.append(Vector2(p.x, maxf(p.y, HAT_EDGE_Y)))
	return out if seen else PackedVector2Array()


## 성별 눈 크기: 눈 도형마다 제 눈 가운데를 기준으로 키우거나 줄인다(깜빡임은 Eyes 노드가 따로 한다).
func _scale_eyes(looks: Array[LookData]) -> void:
	var s: Vector2 = Vector2.ONE
	for look in looks:
		if look.slot == LookData.Slot.GENDER:
			s = look.eye_scale
	for eye in _head.get_node("Eyes").get_children():
		var center: Vector2 = Vector2(signf((eye as Polygon2D).polygon[0].x) * EYE_CENTER.x, EYE_CENTER.y)
		(eye as Node2D).scale = s
		(eye as Node2D).position = center - center * s


## 성별 실루엣: 몸·외곽선·안감의 점을 높이에 따라 옆으로 늘이거나 줄인다(위쪽은 어깨, 아래쪽은 옷자락).
func _reshape(shoulder: float, hem: float) -> void:
	for node: Polygon2D in [body, body.get_node("Outline"), body.get_node("Cloak")]:
		var points: PackedVector2Array = node.polygon
		for i in points.size():
			var t: float = clampf(inverse_lerp(SHOULDER_Y, HEM_Y, points[i].y), 0.0, 1.0)
			points[i].x *= lerpf(shoulder, hem, t)
		node.polygon = points


## node를 같은 부모 안에서 anchor 바로 앞에 둔다(앞에서 뒤로 옮길 때 자리 하나가 당겨지는 것까지 셈).
func _place_before(node: Node, anchor: Node) -> void:
	var index: int = anchor.get_index()
	if node.get_index() < index:
		index -= 1
	node.get_parent().move_child(node, index)


## 옷 장식 조각이 머리 쪽(모자 띠 등)이면 머리에 붙여 같이 올라가게 한다.
func _is_head_part(points: PackedVector2Array) -> bool:
	var sum: float = 0.0
	for p in points:
		sum += p.y
	return not points.is_empty() and sum / points.size() < HEAD_PART_Y


## 머리 부위 입체감 기준 사각형(모자 끝~턱).
func _head_rect() -> Rect2:
	var rect: Rect2 = Rect2((_face as Polygon2D).polygon[0], Vector2.ZERO)
	for node_name in ["Face", "HoodRim", "HoodTip"]:
		for p in (_head.get_node(node_name) as Polygon2D).polygon:
			rect = rect.expand(p)
	return rect


## 얼굴 앞 도형(앞머리·속눈썹 등)은 몸 자식의 맨 뒤(눈 위)에 둔다. 기본 모자를 쓰면 모자 위로 솟는 머리카락은 눌러 숨긴다.
func _show_fronts(looks: Array[LookData], hat_on: bool) -> void:
	var polys: Array[PackedVector2Array] = []
	var colors: PackedColorArray = PackedColorArray()
	var lined: Array[bool] = []
	# 성별 얼굴(눈썹·속눈썹)은 앞머리 위에 보이게 맨 마지막에 둔다.
	var ordered: Array[LookData] = looks.filter(func(l: LookData) -> bool: return l.slot != LookData.Slot.GENDER)
	ordered.append_array(looks.filter(func(l: LookData) -> bool: return l.slot == LookData.Slot.GENDER))
	for look in ordered:
		for i in look.front_polygons.size():
			var points: PackedVector2Array = look.front_polygons[i]
			if hat_on and look.slot == LookData.Slot.HAIR:
				points = _under_hat(points)
				if points.is_empty():
					continue
			polys.append(points)
			colors.append(look.front_colors[i] if i < look.front_colors.size() else Color.WHITE)
			# 장식·머리쓰개 등은 외곽선을 둘러 얼굴 위에서도 또렷하게. 앞머리·성별 얼굴은 선 없이.
			lined.append(look.slot != LookData.Slot.GENDER and look.slot != LookData.Slot.HAIR)
	while _fronts.size() < polys.size():
		var front: Polygon2D = Polygon2D.new()
		front.use_parent_material = true
		_head.add_child(front)
		_fronts.append(front)
	for i in _fronts.size():
		_fronts[i].visible = i < polys.size()
		if i < polys.size():
			_head.move_child(_fronts[i], _head.get_child_count() - 1)
			_fronts[i].polygon = polys[i]
			_fronts[i].color = colors[i]
		# 반투명(안경알 등)은 선이 비쳐 보여서 두르지 않는다.
		BodyLines.outline(_fronts[i], i < polys.size() and lined[i] and colors[i].a >= 0.95, false)
