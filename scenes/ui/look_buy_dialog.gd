class_name LookBuyDialog
extends ModalPanel
# 책임: 외형 창의 구매 확인. 살 외형마다 체크(기본 켬)와 이름·값, 아래에 합계·남는 재화. 체크를 끄면 그 외형은 사지 않는다.
# "구매"를 누르면 confirmed(산 것, 뺀 것). 뺀 것은 외형 창이 고르기 전 값으로 되돌린다. Esc·취소는 닫기만.

signal confirmed(bought: Array[LookData], dropped: Array[LookData])

const PRICE_COLOR: Color = Color(1, 0.86, 0.5)

var _list: VBoxContainer = VBoxContainer.new()
var _total: Label = Label.new()
var _buy: Button = Button.new()
var _cancel: Button = Button.new()
var _items: Array[LookData] = []
var _checks: Array[CheckBox] = []
var _currency: int = 0


func _build_content() -> void:
	title.text = "LOOK_BUY_TITLE"  # 키 그대로(자동 번역)
	_list.add_theme_constant_override("separation", 2)
	box.add_child(_list)
	box.add_child(SectionBox.divider())
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_total)
	_buy.text = "LOOK_BUY_CONFIRM"
	_cancel.text = "CANCEL"
	button_row([_buy, _cancel])
	_buy.pressed.connect(_on_buy)
	_cancel.pressed.connect(hide)


## 살 외형들과 지금 재화로 목록을 채우고 연다. 첫 포커스는 취소(실수로 바로 사지 않게).
func open(items: Array[LookData], currency: int) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_items = items
	_currency = currency
	_checks.clear()
	for look in items:
		var row: HBoxContainer = HBoxContainer.new()
		var check: CheckBox = CheckBox.new()
		check.button_pressed = true
		check.text = tr(look.display_name)
		check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		check.toggled.connect(func(_on: bool) -> void: _update_total())
		var price: Label = Label.new()
		price.text = NumberFormat.group(look.price)
		price.add_theme_color_override("font_color", PRICE_COLOR)
		row.add_child(check)
		row.add_child(price)
		_list.add_child(row)
		_checks.append(check)
	_update_total()
	show()
	_cancel.grab_focus()


func _update_total() -> void:
	var total: int = 0
	for i in _items.size():
		if _checks[i].button_pressed:
			total += _items[i].price
	_total.text = tr("LOOK_BUY_TOTAL") % [NumberFormat.group(total), NumberFormat.group(_currency - total)]
	_buy.disabled = total > _currency


func _on_buy() -> void:
	var bought: Array[LookData] = []
	var dropped: Array[LookData] = []
	for i in _items.size():
		(bought if _checks[i].button_pressed else dropped).append(_items[i])
	hide()
	confirmed.emit(bought, dropped)
