class_name PlayerOutfit
extends Node
# 책임: 장착한 무기의 옷(OutfitData)을 캐릭터 도형(Visual/Body 아래)에 입힌다. 새 그림 없이 도형 점·색만 바꾼다.
# 처음 모습(= 지팡이 마법사)을 기억해 두었다가 apply마다 되돌린 뒤 옷을 덮어쓴다. 노드 이름은 player.tscn과 맞춘다.

## 몸 도형(Visual/Body). Player 씬에서 연결한다.
@export var body: Polygon2D

const Detail = preload("res://scenes/enemies/enemy_detail.gd")
const BodyLines = preload("res://scenes/player/body_lines.gd")

var _defaults: Dictionary = {}
var _extras: Array[Polygon2D] = []
var _fronts: Array[Polygon2D] = []
var _face: Node


## 씬 밖(메뉴 무대의 복제 전)에서도 쓸 수 있게 처음 apply 때 만든다.
func _ensure_ready() -> void:
	if _face != null:
		return
	for node_name in [&"Cloak", &"HoodRim", &"HoodTip", &"Scarf", &"ScarfTail"]:
		_remember(body.get_node(String(node_name)) as Polygon2D)
	_remember(body)
	_remember(body.get_node("Outline") as Polygon2D)
	_face = body.get_node("Face")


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
	# 외형(머리카락 등)을 맨 아래에 깔고 그 위에 옷 장식을 올린다.
	for look in looks:
		for i in look.extra_polygons.size():
			extra_polys.append(look.extra_polygons[i])
			extra_cols.append(look.extra_colors[i] if i < look.extra_colors.size() else Color.WHITE)
	if outfit != null:
		for part in outfit.chain():
			_wear(part)
			for i in part.extra_polygons.size():
				extra_polys.append(part.extra_polygons[i])
				extra_cols.append(part.extra_colors[i] if i < part.extra_colors.size() else Color.WHITE)
	_show_extras(extra_polys, extra_cols)
	_show_fronts(looks)
	# 옷·머리가 바뀌었으니 입체감(그라데이션·빛 선)을 다시 칠한다.
	Detail.refresh(body, false)
	BodyLines.refresh(body)


func _wear(part: OutfitData) -> void:
	_paint(body, part.body_polygon, part.robe_color)
	_paint(body.get_node("Outline") as Polygon2D, part.body_polygon, Color(0, 0, 0, 0))
	_paint(body.get_node("Cloak") as Polygon2D, part.lining_polygon, part.lining_color)
	_paint(body.get_node("HoodRim") as Polygon2D, part.brim_polygon, part.brim_color)
	_paint(body.get_node("HoodTip") as Polygon2D, part.hat_polygon, part.hat_color)
	_paint(body.get_node("Scarf") as Polygon2D, PackedVector2Array(), part.scarf_color)
	_paint(body.get_node("ScarfTail") as Polygon2D, PackedVector2Array(), part.scarf_color)


## 도형이 비어 있지 않으면 바꾸고, 색 알파가 0이 아니면 바꾼다.
func _paint(node: Polygon2D, polygon: PackedVector2Array, color: Color) -> void:
	if not polygon.is_empty():
		node.polygon = polygon
	if color.a > 0.0:
		node.color = color


func _show_extras(polys: Array[PackedVector2Array], colors: PackedColorArray) -> void:
	while _extras.size() < polys.size():
		var extra: Polygon2D = Polygon2D.new()
		extra.use_parent_material = true
		body.add_child(extra)
		# 얼굴·눈 밑에 둔다(장식이 얼굴을 가리지 않게).
		body.move_child(extra, _face.get_index())
		_extras.append(extra)
	for i in _extras.size():
		_extras[i].visible = i < polys.size()
		if i < polys.size():
			_extras[i].polygon = polys[i]
			_extras[i].color = colors[i]


## 얼굴 앞 도형(앞머리·속눈썹 등)은 몸 자식의 맨 뒤(눈 위)에 둔다.
func _show_fronts(looks: Array[LookData]) -> void:
	var polys: Array[PackedVector2Array] = []
	var colors: PackedColorArray = PackedColorArray()
	var lined: Array[bool] = []
	# 성별 얼굴(눈썹·속눈썹)은 앞머리 위에 보이게 맨 마지막에 둔다.
	var ordered: Array[LookData] = looks.filter(func(l: LookData) -> bool: return l.slot != LookData.Slot.GENDER)
	ordered.append_array(looks.filter(func(l: LookData) -> bool: return l.slot == LookData.Slot.GENDER))
	for look in ordered:
		for i in look.front_polygons.size():
			polys.append(look.front_polygons[i])
			colors.append(look.front_colors[i] if i < look.front_colors.size() else Color.WHITE)
			# 장식만 외곽선을 둘러 작은 장식도 얼굴 위에서 또렷하게. 앞머리·얼굴은 선 없이.
			lined.append(look.slot == LookData.Slot.ACCESSORY)
	while _fronts.size() < polys.size():
		var front: Polygon2D = Polygon2D.new()
		front.use_parent_material = true
		body.add_child(front)
		_fronts.append(front)
	for i in _fronts.size():
		_fronts[i].visible = i < polys.size()
		if i < polys.size():
			body.move_child(_fronts[i], body.get_child_count() - 1)
			_fronts[i].polygon = polys[i]
			_fronts[i].color = colors[i]
		# 반투명(안경알 등)은 선이 비쳐 보여서 두르지 않는다.
		BodyLines.outline(_fronts[i], i < polys.size() and lined[i] and colors[i].a >= 0.95, false)
