extends RefCounted
# 책임: 몸에 걸치는 외형(망토·장갑·신발)과 그 보이는 효과(빛 조각)를 캐릭터 도형에 입힌다. 능력치는 없다.
# 망토는 몸 뒤(Body/Back, 어깨 기준으로 살짝 흔들림), 장갑은 두 손 색, 신발은 두 발 색. 노드는 한 번 만들어 다시 쓴다.

const Detail = preload("res://scenes/enemies/enemy_detail.gd")
const BodyLines = preload("res://scenes/player/body_lines.gd")
const SWAY = preload("res://scenes/effects/sway.gd")
const BACK: String = "Back"
const MOTES: String = "FxMotes"
## 망토 도형의 기준점(어깨). LookData 망토 도형은 이 점 기준 좌표다.
const SHOULDER: Vector2 = Vector2(0, -3)
const SWAY_DEG: float = 3.0
const SWAY_SPEED: float = 2.5
## 달릴 때 망토가 뒤로 끌리는 각도(도).
const DRAG_DEG: float = 20.0
const MOTE_AMOUNT: int = 6


## looks 가운데 망토·장갑·신발을 입힌다. hands = 손 도형들(빈손·무기 쥔 손), feet = 발 도형들(색은 부르는 쪽이 먼저 되돌려 둔다).
static func dress(body: Polygon2D, looks: Array[LookData], hands: Array[Polygon2D], feet: Array[Polygon2D]) -> void:
	_show_cloak(body, LookSelect.worn_in(looks, LookData.Slot.CLOAK))
	var gloves: LookData = LookSelect.worn_in(looks, LookData.Slot.GLOVES)
	if gloves != null and gloves.tint.a > 0.0:
		for hand in hands:
			hand.color = gloves.tint
	var shoes: LookData = LookSelect.worn_in(looks, LookData.Slot.SHOES)
	if shoes != null and shoes.tint.a > 0.0:
		for foot in feet:
			foot.color = shoes.tint
	_show_motes(body, looks)


static func _show_cloak(body: Polygon2D, cloak: LookData) -> void:
	var back: Node2D = body.get_node_or_null(BACK) as Node2D
	if back == null:
		back = Node2D.new()
		back.name = BACK
		back.set_script(SWAY)
		back.set("angle_deg", SWAY_DEG)
		back.set("speed", SWAY_SPEED)
		back.set("drag_deg", DRAG_DEG)
		back.position = SHOULDER
		back.show_behind_parent = true
		back.use_parent_material = true
		body.add_child(back)
		# 몸 외곽선·발보다 뒤.
		body.move_child(back, 0)
	var polys: Array[PackedVector2Array] = []
	if cloak != null:
		polys = cloak.extra_polygons
	while back.get_child_count() < polys.size():
		var part: Polygon2D = Polygon2D.new()
		part.use_parent_material = true
		back.add_child(part)
	var rect: Rect2 = Rect2()
	for i in back.get_child_count():
		var part: Polygon2D = back.get_child(i) as Polygon2D
		part.visible = i < polys.size()
		if part.visible:
			part.polygon = polys[i]
			part.color = cloak.extra_colors[i] if i < cloak.extra_colors.size() else Color.WHITE
			for p in polys[i]:
				rect = rect.expand(p) if rect.has_area() else Rect2(p, Vector2(0.01, 0.01))
	if not polys.is_empty():
		Detail.shade_children(back, rect)
		BodyLines.refresh(back)


## fx = "motes"인 외형마다 그 자리에서 빛 조각이 천천히 떠오른다(망토 밑단, 신발 등).
static func _show_motes(body: Polygon2D, looks: Array[LookData]) -> void:
	var wanted: Array[LookData] = looks.filter(func(l: LookData) -> bool: return l.fx == &"motes")
	var existing: Array[CPUParticles2D] = []
	for child in body.get_children():
		if child is CPUParticles2D and String(child.name).begins_with(MOTES):
			existing.append(child)
	while existing.size() < wanted.size():
		var motes: CPUParticles2D = CPUParticles2D.new()
		motes.name = MOTES + str(existing.size())
		motes.amount = MOTE_AMOUNT
		motes.lifetime = 1.4
		motes.gravity = Vector2(0, -6)
		motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		motes.emission_rect_extents = Vector2(6, 1)
		motes.initial_velocity_min = 2.0
		motes.initial_velocity_max = 5.0
		motes.scale_amount_min = 0.6
		motes.scale_amount_max = 1.2
		motes.local_coords = false
		body.add_child(motes)
		existing.append(motes)
	for i in existing.size():
		existing[i].emitting = i < wanted.size()
		existing[i].visible = i < wanted.size()
		if i < wanted.size():
			existing[i].position = wanted[i].fx_offset
			existing[i].color = wanted[i].fx_color
