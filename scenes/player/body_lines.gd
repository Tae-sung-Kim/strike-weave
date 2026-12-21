extends RefCounted
# 책임: 캐릭터 몸(Visual/Body) 위의 부위 도형(후드·얼굴·손·발·스카프·머리카락·장식)에 어두운 외곽선을 두른다.
# 외곽선은 부위 바로 뒤(show_behind_parent)에 그 부위를 조금 넓힌 도형으로 둔다. 몸 재질을 같이 써서 피격 번쩍임도 받는다.
# 옷·머리가 바뀔 때마다 다시 불러도 부위마다 외곽선 노드는 하나만 둔다.

const LINE: String = "Line"
const WIDTH: float = 0.55
const COLOR: Color = Color(0.07, 0.07, 0.1)
## 가로·세로가 이보다 작은 조각은 선을 두르지 않는다.
const MIN_SIZE: float = 1.6
## 외곽선을 두르지 않는 부위(몸 외곽선·입체 효과·눈 등 얼굴 안쪽, 망토 안감).
const SKIP: Array[String] = ["Outline", "Rim", "Gloss", "Cloak", "Eyes", "BlushL", "BlushR", "Mouth"]


static func refresh(body: Polygon2D) -> void:
	# 눈 뒤에 오는 얼굴 앞 도형(앞머리·속눈썹)은 선을 두르면 얼굴이 지저분해져서 눈에서 멈춘다.
	for child in body.get_children():
		if child.name == &"Eyes":
			break
		var part: Polygon2D = child as Polygon2D
		if part == null or part.name in SKIP:
			continue
		outline(part, true, true)


## on = false면 선을 숨긴다. check_size = true면 아주 작은 조각은 두르지 않는다.
static func outline(part: Polygon2D, on: bool, check_size: bool) -> void:
	var line: Polygon2D = part.get_node_or_null(LINE) as Polygon2D
	if not on:
		if line != null:
			line.visible = false
		return
	if line == null:
		line = Polygon2D.new()
		line.name = LINE
		line.color = COLOR
		line.show_behind_parent = true
		line.use_parent_material = true
		part.add_child(line)
	var grown: Array[PackedVector2Array] = []
	if part.polygon.size() >= 3:
		grown = Geometry2D.offset_polygon(part.polygon, WIDTH, Geometry2D.JOIN_ROUND)
	line.visible = part.visible and not grown.is_empty() and (not check_size or _big_enough(part.polygon))
	if line.visible:
		line.polygon = grown[0]


## 아주 작은 조각(단추·보석 등)은 선이 조각보다 두꺼워 보여서 두르지 않는다.
static func _big_enough(points: PackedVector2Array) -> bool:
	var rect: Rect2 = Rect2(points[0], Vector2.ZERO)
	for p in points:
		rect = rect.expand(p)
	return rect.size.x >= MIN_SIZE and rect.size.y >= MIN_SIZE
