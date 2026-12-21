class_name LookGearPage
extends VBoxContainer
# 책임: 외형 창의 "장신구" 탭. 위: 부위(귀걸이·반지·팔찌)마다 가진 낱개를 드롭다운으로 골라 장착(적용 때 저장).
# 아래: 보관함 관리. 부위 하나를 골라 낱개 목록을 보고, 팔거나(바로 저장) 같은 부위 3개를 골라 조합한다(바로 저장).
# 낱개마다 기본 능력치와 추가 옵션 수치가 다르다(AccessoryItems). 바뀌면 changed.

signal changed
## 조합으로 새 낱개를 만들었다(외형 창이 결과 창을 띄운다).
signal fused(item: Dictionary)

@export var run: RunData
@export var title_color: Color = Color(1, 0.86, 0.5)
@export var list_height: float = 72.0
@export var chip_color: Color = Color(0.75, 0.95, 0.8)
@export var chip_bg: Color = Color(0.3, 0.6, 0.4, 0.18)
@export var row_font_size: int = 9

var _pending: Dictionary = {}
var _dropdowns: Array[OptionButton] = []
## 부위마다 드롭다운 항목의 uid(0번은 "없음").
var _uids: Array[Array] = []
## 지금 효과: 능력치마다 작은 칩(같은 능력치는 더해서 하나).
var _summary: HFlowContainer = HFlowContainer.new()
var _summary_title: Label = Label.new()
## 방금 조합으로 만든 낱개(목록에서 "새로" 표시).
var _new_uid: int = 0
var _manage_slot: int = 0
var _slot_buttons: Array[Button] = []
var _count_label: Label = Label.new()
var _list: VBoxContainer = VBoxContainer.new()
var _picked: Array = []
var _fuse_button: Button = Button.new()
var _message: Label = Label.new()
var _built: bool = false
## 장착 줄·지금 효과(조합 재료를 고르는 동안 접어서 보관함 목록을 넓힌다).
var _equip_part: Array[Control] = []


func _ready() -> void:
	add_theme_constant_override("separation", 3)
	for slot in AccessoryBonus.KEYS.size():
		var row: HBoxContainer = HBoxContainer.new()
		var title: Label = Label.new()
		title.add_theme_color_override("font_color", title_color)
		title.custom_minimum_size.x = 44.0
		title.set_meta("slot", slot)
		row.add_child(title)
		var pick: OptionButton = OptionButton.new()
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.clip_text = true
		pick.fit_to_longest_item = false
		pick.add_theme_font_size_override("font_size", row_font_size)
		pick.item_selected.connect(_on_picked.bind(slot))
		row.add_child(pick)
		add_child(row)
		_equip_part.append(row)
		_dropdowns.append(pick)
		_uids.append([])
	_summary_title.text = "ACC_TOTAL_TITLE"  # 키 그대로(자동 번역)
	_summary_title.add_theme_color_override("font_color", title_color)
	_summary_title.add_theme_font_size_override("font_size", row_font_size)
	add_child(_summary_title)
	_summary.add_theme_constant_override("h_separation", 3)
	_summary.add_theme_constant_override("v_separation", 3)
	add_child(_summary)
	var rule: HSeparator = HSeparator.new()
	add_child(rule)
	_equip_part.append_array([_summary_title, _summary, rule])
	var head: HBoxContainer = HBoxContainer.new()
	var manage_title: Label = Label.new()
	manage_title.text = "ACC_MANAGE_TITLE"
	manage_title.add_theme_color_override("font_color", title_color)
	head.add_child(manage_title)
	for slot in AccessoryBonus.KEYS.size():
		var b: Button = Button.new()
		b.toggle_mode = true
		b.text = "ACC_SLOT_" + AccessoryBonus.KEYS[slot].to_upper()
		b.pressed.connect(_on_manage_slot.bind(slot))
		head.add_child(b)
		_slot_buttons.append(b)
	_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_label.modulate = Color(1, 1, 1, 0.6)
	head.add_child(_count_label)
	add_child(head)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size.y = list_height
	# 보관함 목록이 남는 높이를 모두 쓴다(조합할 때 많이 보이게).
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 1)
	scroll.add_child(_list)
	add_child(scroll)
	var foot: HBoxContainer = HBoxContainer.new()
	_fuse_button.pressed.connect(_on_fuse)
	foot.add_child(_fuse_button)
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_size_override("font_size", row_font_size)
	foot.add_child(_message)
	add_child(foot)
	_built = true


## 저장된 장착을 불러와 목록을 새로 만든다(창을 열 때).
func load_from_save() -> void:
	_pending = SaveManager.get_equipped_accessories().duplicate()
	_picked.clear()
	_message.text = ""
	_refresh()


func is_changed() -> bool:
	for key in AccessoryBonus.KEYS:
		if int(_pending.get(key, 0)) != int(SaveManager.get_equipped_accessories().get(key, 0)):
			return true
	return false


## 고른 것을 저장한다(바뀐 부위만).
func apply() -> void:
	for key in AccessoryBonus.KEYS:
		var uid: int = int(_pending.get(key, 0))
		if uid == int(SaveManager.get_equipped_accessories().get(key, 0)):
			continue
		if uid == 0 or not SaveManager.acc.equip(uid, run.accessories):
			SaveManager.acc.unequip(key)
	SaveManager.save()
	load_from_save()


## 고르는 중인 장신구를 캐릭터에 입힐 도형으로.
func pending_looks() -> Array[LookData]:
	return AccessoryBonus.looks(run.accessories, SaveManager.get_accessory_items(), _pending)


func _on_picked(index: int, slot: int) -> void:
	var list: Array = _uids[slot]
	_pending[AccessoryBonus.KEYS[slot]] = 0 if index <= 0 or index > list.size() else list[index - 1]
	_refresh_summary()
	_refresh_list()
	changed.emit()


func _on_manage_slot(slot: int) -> void:
	_manage_slot = slot
	_picked.clear()
	_message.text = ""
	_refresh_list()


## 부위의 낱개들(좋은 순: 보스 전리품 → 옵션 많은 순 → 기본 수치 높은 순).
func _items_of(slot: int) -> Array:
	var out: Array = []
	for it in SaveManager.get_accessory_items():
		var def: AccessoryData = AccessoryBonus.find(run.accessories, it["id"])
		if def != null and def.slot == slot:
			out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: bool = AccessoryBonus.find(run.accessories, a["id"]).boss_trophy
		var tb: bool = AccessoryBonus.find(run.accessories, b["id"]).boss_trophy
		if ta != tb:
			return ta
		if a["opts"].size() != b["opts"].size():
			return a["opts"].size() > b["opts"].size()
		return a["roll"] > b["roll"])
	return out


func _refresh() -> void:
	if not _built:
		return
	for row in get_children():
		for child in row.get_children():
			if child is Label and child.has_meta("slot"):
				child.text = tr("ACC_SLOT_" + AccessoryBonus.KEYS[child.get_meta("slot")].to_upper())
	for slot in _dropdowns.size():
		var key: String = AccessoryBonus.KEYS[slot]
		var pick: OptionButton = _dropdowns[slot]
		pick.clear()
		pick.add_item("ACC_NONE")
		var uids: Array = []
		var current: int = int(_pending.get(key, 0))
		for it in _items_of(slot):
			uids.append(int(it["uid"]))
			pick.add_item(AccessoryBonus.item_text(AccessoryBonus.find(run.accessories, it["id"]), it))
			if int(it["uid"]) == current:
				pick.select(uids.size())
		_uids[slot] = uids
		if not uids.has(current):
			_pending[key] = 0
			pick.select(0)
	_refresh_summary()
	_refresh_list()


func _refresh_summary() -> void:
	# 같은 능력치는 더해서 한 번만 보인다(예: 이동 속도 세 개 → 하나).
	var lines: PackedStringArray = AccessoryBonus.total_texts(run.accessories, SaveManager.get_accessory_items(), _pending)
	for c in _summary.get_children():
		_summary.remove_child(c)
		c.queue_free()
	if lines.is_empty():
		lines.append(tr("ACC_NO_EFFECT"))
	for line in lines:
		_summary.add_child(_chip(line))


## 관리 목록: 낱개마다 조합 선택 칸(이름·수치)과 판매 버튼. 장착 중(저장된 것·고르는 중인 것)은 고를 수도 팔 수도 없다.
func _refresh_list() -> void:
	if not _built:
		return
	for i in _slot_buttons.size():
		_slot_buttons[i].button_pressed = i == _manage_slot
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var rules: AccessoryRules = AccessoryBonus.RULES
	_count_label.text = tr("ACC_COUNT") % [SaveManager.get_accessory_items().size(), rules.max_items]
	var items: Array = _items_of(_manage_slot)
	if items.is_empty():
		var empty: Label = Label.new()
		empty.text = "ACC_LIST_EMPTY"
		empty.modulate = Color(1, 1, 1, 0.6)
		_list.add_child(empty)
	for it in items:
		var uid: int = int(it["uid"])
		var def: AccessoryData = AccessoryBonus.find(run.accessories, it["id"])
		var worn: bool = SaveManager.acc.is_equipped(uid) or _pending.values().has(uid)
		# 줄 전체가 조합 선택 칸: 누르면 금빛 테두리로 골라진다(장착 중은 못 고름). 앞에 코드로 그린 부위 아이콘.
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _row_style(_picked.has(uid)))
		# 카드를 덮는 투명 버튼(PanelContainer가 자식을 모두 카드 크기로 펼친다). 판매 버튼은 그 위에 있어 따로 눌린다.
		var hit: Button = Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.disabled = worn
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.pressed.connect(_on_row_pressed.bind(uid, card))
		card.add_child(hit)
		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var icon: AccessoryIcon = AccessoryIcon.new()
		icon.setup(def)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if worn:
			icon.modulate = Color(1, 1, 1, 0.5)
		row.add_child(icon)
		# 두 줄: 이름(+장착 중·새로 표시) / 능력치(흐리게).
		var text: VBoxContainer = VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tags: String = (" " + tr("ACC_WORN_TAG") if worn else "") + (" " + tr("ACC_NEW_TAG") if uid == _new_uid else "")
		var name_color: Color = PickupLook.TROPHY_GOLD if def.boss_trophy else Color.WHITE
		text.add_child(_row_label(def.label_text() + tags, Color(name_color, 0.5) if worn else name_color))
		var stats: PackedStringArray = [AccessoryBonus.describe(def, it)]
		stats.append_array(AccessoryBonus.option_texts(it))
		text.add_child(_row_label(" · ".join(stats), Color(0.75, 0.78, 0.86, 0.5 if worn else 0.9)))
		row.add_child(text)
		var sell: Button = Button.new()
		sell.text = tr("ACC_SELL") % SaveManager.acc.sell_price_of(def)
		sell.add_theme_font_size_override("font_size", row_font_size)
		sell.disabled = worn
		sell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell.pressed.connect(_on_sell.bind(uid))
		row.add_child(sell)
		_list.add_child(card)
	_fuse_button.text = tr("ACC_FUSE") % [_picked.size(), rules.fuse_count, rules.fuse_cost]
	_fuse_button.disabled = not SaveManager.acc.can_fuse(_picked, run.accessories)
	_fold_equip()


## 조합 재료를 하나라도 고르면 위쪽 장착 칸을 접어 목록을 더 보이게 한다.
func _fold_equip() -> void:
	for c in _equip_part:
		c.visible = _picked.is_empty()


func _row_label(value: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", row_font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 60.0
	return label


## 능력치 칩 하나(둥근 바탕 + 글자).
func _chip(text: String) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = chip_bg
	style.set_corner_radius_all(4)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", style)
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", row_font_size)
	label.add_theme_color_override("font_color", chip_color)
	chip.add_child(label)
	return chip


func _row_style(picked: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.85, 0.68, 0.3, 0.16) if picked else Color(1, 1, 1, 0.03)
	style.border_color = PickupLook.TROPHY_GOLD if picked else Color(1, 1, 1, 0.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style


## 줄을 누르면 조합 재료로 고르거나 뺀다.
func _on_row_pressed(uid: int, card: PanelContainer) -> void:
	_on_check(not _picked.has(uid), uid)
	card.add_theme_stylebox_override("panel", _row_style(_picked.has(uid)))


func _on_check(on: bool, uid: int) -> void:
	if on and not _picked.has(uid):
		_picked.append(uid)
	elif not on:
		_picked.erase(uid)
	var rules: AccessoryRules = AccessoryBonus.RULES
	_fuse_button.text = tr("ACC_FUSE") % [_picked.size(), rules.fuse_count, rules.fuse_cost]
	_fuse_button.disabled = not SaveManager.acc.can_fuse(_picked, run.accessories)
	_fold_equip()


func _on_sell(uid: int) -> void:
	var got: int = SaveManager.acc.sell(uid, run.accessories)
	if got > 0:
		SaveManager.save()
		_picked.erase(uid)
		_message.text = tr("ACC_SOLD") % got
		_refresh()
		changed.emit()


func _on_fuse() -> void:
	var made: Dictionary = SaveManager.acc.fuse(_picked, run.accessories)
	if made.is_empty():
		return
	SaveManager.save()
	_picked.clear()
	_message.text = ""
	_new_uid = int(made["uid"])
	_refresh()
	changed.emit()
	fused.emit(made)
