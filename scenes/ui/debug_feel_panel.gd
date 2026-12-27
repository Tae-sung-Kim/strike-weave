class_name DebugFeelPanel
extends CanvasLayer
# 책임: F1로 켜고 끄는 타격감 조정 패널(디버그 빌드 전용). FeelConfig의 float @export마다 슬라이더+값을 자동으로 만든다.
# 슬라이더를 움직이면 바로 반영. "저장"은 data/feel/default_feel.tres에 쓴다. 패널은 게임을 멈춰도 동작한다.

@export var panel_width: float = 230.0

var _rows: VBoxContainer = VBoxContainer.new()
var _box: PanelContainer = PanelContainer.new()
var _status: Label = Label.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box.custom_minimum_size.x = panel_width
	_box.position = Vector2(8, 60)
	var col: VBoxContainer = VBoxContainer.new()
	var title: Label = Label.new()
	title.text = "FEEL (F1)"
	col.add_child(title)
	_rows.add_theme_constant_override("separation", 1)
	col.add_child(_rows)
	var save: Button = Button.new()
	save.text = "DEBUG_FEEL_SAVE"
	save.focus_mode = Control.FOCUS_NONE
	save.pressed.connect(_on_save_pressed)
	col.add_child(save)
	col.add_child(_status)
	_box.add_child(col)
	add_child(_box)
	_build_rows()
	_box.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle"):
		_box.visible = not _box.visible
		get_viewport().set_input_as_handled()


## float이고 에디터에 보이는 변수마다 한 줄. 범위는 @export_range 힌트("최소,최대,간격")에서 읽는다.
func _build_rows() -> void:
	var config: FeelConfig = Feel.config
	for prop in config.get_property_list():
		if prop["type"] != TYPE_FLOAT or not (prop["usage"] & PROPERTY_USAGE_EDITOR):
			continue
		var parts: PackedStringArray = String(prop["hint_string"]).split(",")
		var lo: float = parts[0].to_float() if parts.size() > 1 else 0.0
		var hi: float = parts[1].to_float() if parts.size() > 1 else 10.0
		var step: float = parts[2].to_float() if parts.size() > 2 else 0.01
		_rows.add_child(_make_row(config, prop["name"], lo, hi, step))


func _make_row(config: FeelConfig, key: String, lo: float, hi: float, step: float) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var name_label: Label = Label.new()
	name_label.text = key
	name_label.theme_type_variation = &"LabelTiny"
	name_label.custom_minimum_size.x = 96
	row.add_child(name_label)
	var slider: HSlider = HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.value = config.get(key)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var value_label: Label = Label.new()
	value_label.theme_type_variation = &"LabelTiny"
	value_label.custom_minimum_size.x = 34
	value_label.text = _fmt(slider.value, step)
	row.add_child(value_label)
	slider.value_changed.connect(func(v: float) -> void:
		config.set(key, v)
		value_label.text = _fmt(v, step))
	return row


func _fmt(v: float, step: float) -> String:
	return "%d" % roundi(v) if step >= 1.0 else ("%.3f" % v if step < 0.01 else "%.2f" % v)


func _on_save_pressed() -> void:
	var err: int = ResourceSaver.save(Feel.config, Feel.CONFIG_PATH)
	_status.text = tr("DEBUG_FEEL_SAVED") if err == OK else tr("DEBUG_FEEL_SAVE_FAILED") % err
