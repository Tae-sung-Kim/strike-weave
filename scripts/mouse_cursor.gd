class_name MouseCursor
extends Node
# 책임: 마우스 모양. 싸우는 동안은 창날 네 개 조준점, 메뉴와 창에서는 창촉 화살표. 그림은 아래 SVG 글자로 그려 화면 배율에 맞춘다. RunManager가 붙인다.

const BASE_HEIGHT: float = 360.0
## 게임 화면이 커져도 이 배율을 넘지 않는다(웹 브라우저는 128px보다 큰 커서를 막는다).
const MAX_SCALE: float = 4.0
## 기본 배율(640x360)에서 커서 한 변 = 40 × 이 값.
const BASE_SIZE: float = 0.7
const SVG: String = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 40 40\" width=\"40\" height=\"40\">%s</svg>"
const EDGE: String = "stroke=\"#120c18\" stroke-width=\"2.2\" stroke-linejoin=\"round\""
## 조준점의 창날 하나(위쪽). 45도부터 90도씩 돌려 네 개를 놓는다.
const BLADE: String = "<g transform=\"rotate(%d 20 20)\"><path d=\"M20 0.5L24.5 6L20 14.5L15.5 6Z\" fill=\"#fffaf0\" " + EDGE + "/><path d=\"M20 0.5L24.5 6L20 14.5Z\" fill=\"#e2cfa4\"/></g>"
const GEM: String = "<path d=\"M20 16.8L23.2 20L20 23.2L16.8 20Z\" fill=\"#ffc02e\" " + EDGE + "/><path d=\"M20 16.8L23.2 20L20 20Z\" fill=\"#d98a1c\"/>"
const AIM: String = BLADE % 45 + BLADE % 135 + BLADE % 225 + BLADE % 315 + GEM
const ARROW: String = "<path d=\"M2 2L31 14L19 19L14 31Z\" fill=\"#fffaf0\" " + EDGE + "/><path d=\"M2 2L19 19L14 31Z\" fill=\"#e2cfa4\"/><path d=\"M21 17L26.5 21L21 26.5L17 21Z\" fill=\"#ffc02e\" " + EDGE + "/>"
## 누르는 점(그림 크기에 대한 비율).
const AIM_TIP: Vector2 = Vector2(0.5, 0.5)
const ARROW_TIP: Vector2 = Vector2(0.05, 0.05)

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
	# 텍스처로 넘기면 끌 때 그래픽 자원이 남았다는 경고가 나서 그림 그대로 넘긴다.
	var image: Image = draw(AIM if _fighting else ARROW, get_window().size.y / BASE_HEIGHT)
	var tip: Vector2 = Vector2(image.get_size()) * (AIM_TIP if _fighting else ARROW_TIP)
	for shape: Input.CursorShape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(image, shape, tip)


static func draw(shapes: String, screen_scale: float) -> Image:
	var image: Image = Image.new()
	image.load_svg_from_string(SVG % shapes, clampf(screen_scale, 1.0, MAX_SCALE) * BASE_SIZE)
	return image
