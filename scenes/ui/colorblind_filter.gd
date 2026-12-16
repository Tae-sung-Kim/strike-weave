class_name ColorblindFilter
extends CanvasLayer
# 책임: 색약 보정 필터. 화면 전체를 덮는 셰이더 한 장(shaders/colorblind.gdshader). mode 0이면 숨긴다.
# SaveManager가 자식으로 두고 설정이 바뀔 때 set_mode로 맞춘다. 마우스 입력은 막지 않는다.

var _rect: ColorRect
var _material: ShaderMaterial


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = ShaderMaterial.new()
	_material.shader = load("res://shaders/colorblind.gdshader")
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	add_child(_rect)
	set_mode(0)


## 0 = 끔, 1 = 적색약, 2 = 녹색약, 3 = 청색약.
func set_mode(mode: int) -> void:
	_rect.visible = mode > 0
	_material.set_shader_parameter("mode", mode)
