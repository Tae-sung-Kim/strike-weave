class_name AccessoryIcon
extends Control
# 책임: 장신구 목록의 작은 아이콘을 코드로 그린다(그림 파일 없음). 부위마다 모양: 귀걸이 = 고리 + 늘어진 보석, 반지 = 고리 + 위 보석, 팔찌 = 넓은 고리 + 구슬.
# 색은 장신구 색, 보스 전리품은 금빛 테두리와 은은한 빛.

var slot: AccessoryData.Slot = AccessoryData.Slot.RING
var color: Color = Color.WHITE
var trophy: bool = false


func setup(def: AccessoryData) -> void:
	slot = def.slot
	color = def.color
	trophy = def.boss_trophy
	custom_minimum_size = Vector2(22, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var bg: Color = Color(0.08, 0.08, 0.11)
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	# 모양은 18px 기준으로 그리고 실제 크기에 맞춰 키운다.
	var k: float = minf(size.x, size.y) / 18.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var c: Vector2 = Vector2(9, 9)
	if trophy:
		draw_circle(c, 8.0, Color(PickupLook.TROPHY_GOLD, 0.18))
	var ink: Color = Color(0, 0, 0, 0.9)
	match slot:
		AccessoryData.Slot.EARRING:
			draw_arc(c + Vector2(0, -3), 3.0, PI * 0.9, PI * 2.1, 10, ink, 2.6)
			draw_arc(c + Vector2(0, -3), 3.0, PI * 0.9, PI * 2.1, 10, color.lightened(0.3), 1.2)
			_gem(c + Vector2(0, 3.5), 3.2)
		AccessoryData.Slot.RING:
			draw_arc(c + Vector2(0, 2), 4.2, 0.0, TAU, 16, ink, 3.2)
			draw_arc(c + Vector2(0, 2), 4.2, 0.0, TAU, 16, color.lightened(0.3), 1.6)
			_gem(c + Vector2(0, -3.5), 2.6)
		AccessoryData.Slot.BRACELET:
			draw_arc(c, 5.5, 0.0, TAU, 18, ink, 3.2)
			draw_arc(c, 5.5, 0.0, TAU, 18, color.darkened(0.1), 1.6)
			for i in 4:
				var p: Vector2 = c + Vector2.from_angle(TAU * i / 4.0 + PI / 4.0) * 5.5
				draw_circle(p, 1.6, ink)
				draw_circle(p, 1.1, color.lightened(0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var frame: Color = PickupLook.TROPHY_GOLD if trophy else Color(1, 1, 1, 0.18)
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), frame, false, 1.0)


func _gem(at: Vector2, r: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 0.8, 0), at + Vector2(0, r), at + Vector2(-r * 0.8, 0)])
	draw_colored_polygon(pts, color)
	var outline: PackedVector2Array = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(0, 0, 0, 0.9), 1.0)
	draw_circle(at + Vector2(-r * 0.25, -r * 0.3), r * 0.22, Color(1, 1, 1, 0.7))
