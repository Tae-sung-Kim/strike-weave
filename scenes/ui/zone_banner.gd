class_name ZoneBanner
extends CanvasLayer
# 책임: 방에 들어올 때(Events.room_entered) 지역 이름을, 무한 모드에서 시작 지점이 열리면(Events.checkpoint_opened) 그 알림을 화면 위쪽에 잠깐 띄웠다 지운다. RunManager가 자식으로 든다.

@export var show_time: float = 1.2
@export var fade_time: float = 0.3
@export var font_size: int = 18
@export var top: float = 50.0
@export var checkpoint_color: Color = Color(1.0, 0.85, 0.35)

var _label: Label
var _tween: Tween


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_label.position.y = top
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 3)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.modulate.a = 0.0
	add_child(_label)
	Events.room_entered.connect(_on_room_entered)
	Events.checkpoint_opened.connect(_on_checkpoint_opened)


func _on_room_entered(zone: RoomZone) -> void:
	if zone == null:
		return
	_show(tr(zone.display_name), Color(zone.color, 1.0))


## 보스 뒤 쉬는 동안 읽을 수 있게 지역 이름보다 두 배 오래 띄운다.
func _on_checkpoint_opened(stage: int) -> void:
	_show(tr("BANNER_CHECKPOINT") % stage, checkpoint_color, show_time * 2.0)


func _show(text: String, color: Color, hold: float = -1.0) -> void:
	_label.text = text
	_label.modulate = color
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(hold if hold > 0.0 else show_time)
	_tween.tween_property(_label, "modulate:a", 0.0, fade_time)
