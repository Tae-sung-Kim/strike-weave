class_name MouseCursor
extends Node
# 책임: 마우스 모양. 싸우는 동안은 조준점, 메뉴와 창에서는 화살표. 그림은 아래 글자 격자로 만들고 화면 배율에 맞춰 키운다. RunManager가 붙인다.

## 색은 거의 다 속성·적 투사체(기본 빨강, 보스 분홍)가 쓰므로 흰색과 검은 테두리의 대비로 띄운다.
const COLOR: Color = Color.WHITE
const OUTLINE: Color = Color(0.06, 0.05, 0.1)
const BASE_HEIGHT: int = 360
## 게임 화면이 커져도 이 배율을 넘지 않는다(웹 브라우저는 큰 커서를 막는다).
const MAX_SCALE: int = 4
const AIM: Array[String] = [
	"........XXX........",
	"........XXX........",
	"........XXX........",
	"......XXXXXXX......",
	".....XXXXXXXXX.....",
	"....XX.......XX....",
	"...XX.........XX...",
	"...XX.........XX...",
	"XXXXX....X....XXXXX",
	"XXXXX...XXX...XXXXX",
	"XXXXX....X....XXXXX",
	"...XX.........XX...",
	"...XX.........XX...",
	"....XX.......XX....",
	".....XXXXXXXXX.....",
	"......XXXXXXX......",
	"........XXX........",
	"........XXX........",
	"........XXX........",
]
const ARROW: Array[String] = [
	"X.......",
	"XX......",
	"XXX.....",
	"XXXX....",
	"XXXXX...",
	"XXXXXX..",
	"XXXXXXX.",
	"XXXXXXXX",
	"XXXXX...",
	"XX.XX...",
	"X...XX..",
	"....XX..",
]

var _fighting: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size_changed.connect(_apply)
	_apply()


func _process(_delta: float) -> void:
	var fighting: bool = is_fighting(get_tree())
	if fighting != _fighting:
		_fighting = fighting
		_apply()


## 아레나에서 멈추지 않은 동안. 창(일시정지·클리어·의뢰·결과)은 모두 게임을 멈추고 열린다.
static func is_fighting(tree: SceneTree) -> bool:
	return not tree.paused and tree.current_scene is Arena


func _apply() -> void:
	var px: int = clampi(get_window().size.y / BASE_HEIGHT, 1, MAX_SCALE)
	var rows: Array[String] = AIM if _fighting else ARROW
	# 테두리 한 칸 안쪽: 조준점은 가운데, 화살표는 끝.
	var tip: Vector2 = Vector2(rows[0].length(), rows.size()) / 2.0 + Vector2.ONE if _fighting else Vector2.ONE
	# 텍스처로 넘기면 끌 때 그래픽 자원이 남았다는 경고가 나서 그림 그대로 넘긴다.
	var image: Image = draw(rows, px)
	for shape: Input.CursorShape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(image, shape, tip * px)


## 격자 → 그림(순수 계산). X는 색, X에 닿은 빈칸은 검은 테두리.
static func draw(rows: Array[String], px: int) -> Image:
	var size: Vector2i = Vector2i(rows[0].length() + 2, rows.size() + 2)
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for color: Color in [OUTLINE, COLOR]:
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] != "X":
					continue
				if color == COLOR:
					image.set_pixel(x + 1, y + 1, color)
				else:
					image.fill_rect(Rect2i(x, y, 3, 3), color)
	image.resize(size.x * px, size.y * px, Image.INTERPOLATE_NEAREST)
	return image
