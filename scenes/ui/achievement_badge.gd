class_name AchievementBadge
extends Control
# 책임: 업적 뱃지를 코드로 그린다(그림 파일 없음). 분류마다 모양: 진행 = 방패, 기록 = 별, 콤보 = 마름모, 수집 = 보석 원, 비밀 = 물음표 원, 전투 = 교차한 칼 팔각형.
# 달성하면 금빛, 아니면 회색. 18px 기준으로 그리고 크기에 맞춰 키운다.

const GOLD: Color = Color(1.0, 0.8, 0.3)
const GOLD_DARK: Color = Color(0.55, 0.38, 0.1)
const GRAY: Color = Color(0.42, 0.42, 0.48)
const GRAY_DARK: Color = Color(0.2, 0.2, 0.25)

var category: AchievementData.Category = AchievementData.Category.PROGRESS
var done: bool = false


func setup(def: AchievementData, is_done: bool, side: float = 22.0) -> void:
	category = def.category
	done = is_done
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var k: float = minf(size.x, size.y) / 18.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var fill: Color = GOLD if done else GRAY
	var edge: Color = GOLD_DARK if done else GRAY_DARK
	var c: Vector2 = Vector2(9, 9)
	var shape: PackedVector2Array
	match category:
		AchievementData.Category.PROGRESS:
			shape = PackedVector2Array([Vector2(3, 3), Vector2(15, 3), Vector2(15, 9), Vector2(9, 16), Vector2(3, 9)])
		AchievementData.Category.RECORD:
			shape = PackedVector2Array()
			for i in 10:
				shape.append(c + Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * (7.5 if i % 2 == 0 else 3.4))
		AchievementData.Category.COMBO:
			shape = PackedVector2Array([Vector2(9, 1.5), Vector2(16.5, 9), Vector2(9, 16.5), Vector2(1.5, 9)])
		AchievementData.Category.BATTLE:
			shape = PackedVector2Array()
			for i in 8:
				shape.append(c + Vector2.from_angle(PI / 8.0 + TAU * i / 8.0) * 7.6)
		_:
			shape = PackedVector2Array()
			for i in 16:
				shape.append(c + Vector2.from_angle(TAU * i / 16.0) * 7.0)
	draw_colored_polygon(shape, fill)
	var outline: PackedVector2Array = shape.duplicate()
	outline.append(shape[0])
	draw_polyline(outline, edge, 1.2)
	# 안쪽 표식: 방패 = 줄, 보석 = 작은 원, 비밀 = 물음표 점, 나머지 = 반짝임.
	match category:
		AchievementData.Category.PROGRESS:
			draw_line(Vector2(9, 5), Vector2(9, 13), edge, 1.2)
		AchievementData.Category.COLLECT:
			draw_circle(c, 2.6, edge)
		AchievementData.Category.BATTLE:
			draw_line(Vector2(5, 5), Vector2(13, 13), edge, 1.4)
			draw_line(Vector2(13, 5), Vector2(5, 13), edge, 1.4)
		AchievementData.Category.SECRET:
			draw_arc(c + Vector2(0, -1.5), 2.4, PI, TAU + PI * 0.4, 8, edge, 1.3)
			draw_circle(c + Vector2(0, 4), 0.9, edge)
	if done:
		draw_circle(c + Vector2(-2.5, -3), 1.1, Color(1, 1, 1, 0.8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
