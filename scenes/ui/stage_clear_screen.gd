class_name StageClearScreen
extends CanvasLayer
# 책임: 단계를 깬 직후 클리어 시간과 기록을 보여 주고 "다음 단계 / 다시 도전 / 메인으로"를 고르게 한다.
# Events.stage_clear_offered를 받아 열고, 고르면 Events.stage_clear_chosen(choice)로 알린다. 게임이 멈춘 동안 동작한다(PROCESS_MODE_ALWAYS).

@export var dim_color: Color = Color(0.02, 0.02, 0.05, 0.7)
@export var title_color: Color = Color(1, 0.86, 0.5)
@export var new_record_color: Color = Color(1.0, 0.9, 0.4)
## 결과 화면 버튼과 같은 크기.
@export var button_size: Vector2 = Vector2(80, 24)
## 열린 뒤 이 시간(초) 동안은 선택 입력을 무시한다(연타 방지).
@export var input_guard_time: float = 0.8

var _opened_msec: int = 0
var _title: Label
var _info: Label
var _next: Button
var _retry: Button
var _menu: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 22
	_build()
	hide()
	Events.stage_clear_offered.connect(_on_offered)


func _build() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim: ColorRect = ColorRect.new()
	dim.color = dim_color
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	_title = _label(&"LabelTitle")
	_title.add_theme_color_override("font_color", title_color)
	box.add_child(_title)
	_info = _label(&"")
	box.add_child(_info)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_next = _button("STAGE_CLEAR_NEXT", &"next")
	_retry = _button("STAGE_CLEAR_RETRY", &"retry")
	_menu = _button("TO_MENU", &"menu")
	# 메인으로·다시 도전은 왼쪽, 진행(다음 단계)은 오른쪽.
	buttons.add_child(_menu)
	buttons.add_child(_retry)
	buttons.add_child(_next)


func _label(variation: StringName) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if variation != &"":
		label.theme_type_variation = variation
	return label


func _button(text_key: String, choice: StringName) -> Button:
	var button: Button = Button.new()
	button.text = text_key
	button.custom_minimum_size = button_size
	button.pressed.connect(_choose.bind(choice))
	button.mouse_entered.connect(button.grab_focus)
	return button


## 화면에 보일 글자(순수 계산): 제목, 안내 줄들. info = {stage, unit, time, best, new_record}.
static func lines(info: Dictionary, unit_format: String, time_format: String, best_format: String, new_text: String) -> Array[String]:
	var out: Array[String] = [unit_format % info["stage"]]
	out.append(time_format % RunRecords.time_text(info["time"]))
	out.append(best_format % RunRecords.time_text(info["best"]))
	if info["new_record"]:
		out.append(new_text)
	return out


func _on_offered(info: Dictionary) -> void:
	_opened_msec = Time.get_ticks_msec()
	var text: Array[String] = lines(info, tr("STAGE_CLEAR_TITLE"), tr("STAGE_CLEAR_TIME"), tr("STAGE_CLEAR_BEST"), tr("STAGE_CLEAR_NEW"))
	_title.text = text[0]
	_info.text = "\n".join(text.slice(1))
	_info.add_theme_color_override("font_color", new_record_color if info["new_record"] else Color.WHITE)
	_next.text = "STAGE_CLEAR_NEXT"
	_retry.text = "STAGE_CLEAR_RETRY"
	_menu.text = "TO_MENU"
	show()
	_next.grab_focus()


func _choose(choice: StringName) -> void:
	if not InputGuard.is_open_for_input(_opened_msec, Time.get_ticks_msec(), input_guard_time):
		return
	hide()
	Events.stage_clear_chosen.emit(choice)
