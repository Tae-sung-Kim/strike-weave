class_name AccFuseDialog
extends ModalPanel
# 책임: 장신구 조합 결과 창. 새로 만든 낱개의 아이콘·이름과 능력치(칩)를 보여 준다. 확인을 누르면 닫힌다.

const STAT_COLOR: Color = Color(0.75, 0.95, 0.8)
const CHIP_BG: Color = Color(0.3, 0.6, 0.4, 0.18)

var _card: HBoxContainer = HBoxContainer.new()
var _ok: Button = Button.new()


func _build_content() -> void:
	title.text = "ACC_FUSE_RESULT"  # 키 그대로(자동 번역)
	_card.add_theme_constant_override("separation", 8)
	box.add_child(_card)
	_ok.text = "ACC_FUSE_OK"
	button_row([_ok])
	_ok.pressed.connect(hide)


func open(def: AccessoryData, item: Dictionary) -> void:
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	var icon: AccessoryIcon = AccessoryIcon.new()
	icon.setup(def)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card.add_child(icon)
	var text: VBoxContainer = VBoxContainer.new()
	text.add_theme_constant_override("separation", 3)
	var name_label: Label = Label.new()
	name_label.text = def.label_text()
	name_label.add_theme_color_override("font_color", PickupLook.TROPHY_GOLD if def.boss_trophy else Color.WHITE)
	text.add_child(name_label)
	var stats: PackedStringArray = [AccessoryBonus.describe(def, item)]
	stats.append_array(AccessoryBonus.option_texts(item))
	for line in stats:
		var chip: PanelContainer = PanelContainer.new()
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = CHIP_BG
		style.set_corner_radius_all(4)
		style.content_margin_left = 5
		style.content_margin_right = 5
		chip.add_theme_stylebox_override("panel", style)
		var label: Label = Label.new()
		label.text = line
		label.add_theme_font_size_override("font_size", 10)
		label.add_theme_color_override("font_color", STAT_COLOR)
		chip.add_child(label)
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		text.add_child(chip)
	_card.add_child(text)
	show()
	_ok.grab_focus()
