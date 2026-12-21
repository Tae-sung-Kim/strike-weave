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
## 방금 조합한 낱개 표시 색(배지·왼쪽 띠).
@export var new_color: Color = Color(0.45, 0.95, 0.75)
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
## 장착 화면(부위 드롭다운·지금 효과)과 보관함 화면(목록·판매·조합). 외형 창의 탭으로 하나만 보인다.
## 조합 전에 묻는 확인 창(외형 창이 넣어 준다. 없으면 묻지 않고 바로 조합).
var confirm: ConfirmDialog
var _equip_part: Array[Control] = []
var _store_part: Array[Control] = []
## 부위 이름 글자와 장착 낱개 칸(부위 순서).
var _titles: Array[Label] = []
var _details: Array[HBoxContainer] = []


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	# 장착 화면은 세로 스크롤 안에(옵션이 많아 칩이 줄바꿈돼도 아래 버튼을 밀지 않게).
	var equip_scroll: ScrollContainer = ScrollContainer.new()
	equip_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	equip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var equip_box: VBoxContainer = VBoxContainer.new()
	equip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip_box.add_theme_constant_override("separation", 4)
	equip_scroll.add_child(equip_box)
	add_child(equip_scroll)
	_equip_part.append(equip_scroll)
	# 부위마다 카드 하나: 위 = 부위 이름 + 드롭다운, 아래 = 장착한 낱개의 아이콘·능력치 칩(드롭다운은 글자가 잘리니 전부 보이게).
	for slot in AccessoryBonus.KEYS.size():
		var card_box: VBoxContainer = VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 3)
		var row: HBoxContainer = HBoxContainer.new()
		var title: Label = Label.new()
		title.add_theme_color_override("font_color", title_color)
		title.custom_minimum_size.x = 44.0
		_titles.append(title)
		row.add_child(title)
		var pick: OptionButton = OptionButton.new()
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.clip_text = true
		pick.fit_to_longest_item = false
		pick.add_theme_font_size_override("font_size", row_font_size)
		pick.item_selected.connect(_on_picked.bind(slot))
		row.add_child(pick)
		card_box.add_child(row)
		var detail: HBoxContainer = HBoxContainer.new()
		detail.add_theme_constant_override("separation", 6)
		card_box.add_child(detail)
		_details.append(detail)
		equip_box.add_child(_card(card_box))
		_dropdowns.append(pick)
		_uids.append([])
	_summary_title.text = "ACC_TOTAL_TITLE"  # 키 그대로(자동 번역)
	_summary_title.add_theme_color_override("font_color", title_color)
	_summary_title.add_theme_font_size_override("font_size", row_font_size)
	var total_box: VBoxContainer = VBoxContainer.new()
	total_box.add_theme_constant_override("separation", 3)
	total_box.add_child(_summary_title)
	_summary.add_theme_constant_override("h_separation", 3)
	_summary.add_theme_constant_override("v_separation", 3)
	total_box.add_child(_summary)
	equip_box.add_child(_card(total_box))
	var head: HBoxContainer = HBoxContainer.new()
	# 제목("보관함")은 외형 창의 탭 이름이 대신한다.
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
	_fuse_button.pressed.connect(_ask_fuse)
	foot.add_child(_fuse_button)
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_size_override("font_size", row_font_size)
	foot.add_child(_message)
	add_child(foot)
	_store_part.append_array([head, scroll, foot])
	_built = true


## 저장된 장착을 불러와 목록을 새로 만든다(창을 열 때).
func load_from_save() -> void:
	_pending = SaveManager.get_equipped_accessories().duplicate()
	_picked.clear()
	_message.text = ""
	_new_uid = 0  # "새로" 표시는 창을 다시 열 때까지만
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
	for slot in _titles.size():
		_titles[slot].text = tr("ACC_SLOT_" + AccessoryBonus.KEYS[slot].to_upper())
	for slot in _dropdowns.size():
		var key: String = AccessoryBonus.KEYS[slot]
		var pick: OptionButton = _dropdowns[slot]
		pick.clear()
		pick.add_item("ACC_NONE")
		var uids: Array = []
		var current: int = int(_pending.get(key, 0))
		for it in _items_of(slot):
			uids.append(int(it["uid"]))
			pick.add_item(_pick_text(AccessoryBonus.find(run.accessories, it["id"]), it))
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
	_refresh_details()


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
		card.add_theme_stylebox_override("panel", _row_style(_picked.has(uid), uid == _new_uid))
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
		var tags: String = " " + tr("ACC_WORN_TAG") if worn else ""
		var name_color: Color = PickupLook.TROPHY_GOLD if def.boss_trophy else Color.WHITE
		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_label: Label = _row_label(def.label_text() + tags, Color(name_color, 0.5) if worn else name_color)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF  # 이름은 짧다, 배지가 바로 옆에 붙게
		name_row.add_child(name_label)
		# 방금 조합한 낱개: 이름 옆 금색 배지(이름이 아니라 표시만, 창을 다시 열면 사라진다).
		if uid == _new_uid:
			name_row.add_child(_new_badge())
		text.add_child(name_row)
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


## 장착 화면 또는 보관함 화면만 보인다(보관함은 높이를 다 써서 목록이 많이 보이게).
func show_storage(on: bool) -> void:
	for c in _equip_part:
		c.visible = not on
	for c in _store_part:
		c.visible = on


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


func _row_style(picked: bool, fresh: bool = false) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.85, 0.68, 0.3, 0.16) if picked else (Color(new_color, 0.07) if fresh else Color(1, 1, 1, 0.03))
	style.border_color = PickupLook.TROPHY_GOLD if picked else Color(1, 1, 1, 0.0)
	style.set_border_width_all(1)
	# 방금 만든 낱개: 왼쪽 민트색 띠(금색은 전리품·조합 선택이 쓰니 겹치지 않게).
	if fresh and not picked:
		style.border_color = new_color
		style.border_width_left = 3
		style.border_width_top = 0
		style.border_width_right = 0
		style.border_width_bottom = 0
	style.set_corner_radius_all(4)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style


## 줄을 누르면 조합 재료로 고르거나 뺀다.
func _on_row_pressed(uid: int, card: PanelContainer) -> void:
	_on_check(not _picked.has(uid), uid)
	card.add_theme_stylebox_override("panel", _row_style(_picked.has(uid), uid == _new_uid))


func _on_check(on: bool, uid: int) -> void:
	if on and not _picked.has(uid):
		_picked.append(uid)
	elif not on:
		_picked.erase(uid)
	var rules: AccessoryRules = AccessoryBonus.RULES
	_fuse_button.text = tr("ACC_FUSE") % [_picked.size(), rules.fuse_count, rules.fuse_cost]
	_fuse_button.disabled = not SaveManager.acc.can_fuse(_picked, run.accessories)


func _on_sell(uid: int) -> void:
	var got: int = SaveManager.acc.sell(uid, run.accessories)
	if got > 0:
		SaveManager.save()
		_picked.erase(uid)
		_message.text = tr("ACC_SOLD") % got
		_refresh()
		changed.emit()


## 재료 3개(이름·능력치)와 경고(사라짐, 전리품·옵션이 든 재료, 전리품이 섞여 결과가 일반이 됨)를 보이고 확인받는다.
func _ask_fuse() -> void:
	if confirm == null:
		_on_fuse()
		return
	var items: PackedStringArray = []
	var trophies: int = 0
	var with_opts: bool = false
	for uid in _picked:
		var it: Dictionary = AccessoryItems.find(SaveManager.get_accessory_items(), uid)
		var def: AccessoryData = AccessoryBonus.find(run.accessories, it["id"])
		items.append(AccessoryBonus.item_text(def, it))
		trophies += 1 if def.boss_trophy else 0
		with_opts = with_opts or not it["opts"].is_empty()
	var warnings: PackedStringArray = [tr("ACC_FUSE_WARN_LOST") % _picked.size()]
	if trophies > 0:
		warnings.append(tr("ACC_FUSE_WARN_TROPHY") % trophies)
		if trophies < _picked.size():
			warnings.append(tr("ACC_FUSE_WARN_MIXED"))
	if with_opts:
		warnings.append(tr("ACC_FUSE_WARN_OPTS"))
	confirm.open("ACC_FUSE_ASK", items, warnings, tr("ACC_FUSE") % [_picked.size(), AccessoryBonus.RULES.fuse_count, AccessoryBonus.RULES.fuse_cost], _on_fuse)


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


## 부위 카드 아래 칸: 장착(고르는 중)한 낱개의 아이콘과 능력치 칩. 없으면 흐린 "없음".
func _refresh_details() -> void:
	var items: Array = SaveManager.get_accessory_items()
	for slot in _details.size():
		var detail: HBoxContainer = _details[slot]
		for c in detail.get_children():
			detail.remove_child(c)
			c.queue_free()
		var uid: int = int(_pending.get(AccessoryBonus.KEYS[slot], 0))
		var item: Dictionary = {}
		for it in items:
			if int(it["uid"]) == uid:
				item = it
		var def: AccessoryData = AccessoryBonus.find(run.accessories, item["id"]) if not item.is_empty() else null
		if def == null:
			detail.add_child(_row_label(tr("ACC_NONE"), Color(1, 1, 1, 0.4)))
			continue
		var icon: AccessoryIcon = AccessoryIcon.new()
		icon.setup(def)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		detail.add_child(icon)
		var chips: HFlowContainer = HFlowContainer.new()
		chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chips.add_theme_constant_override("h_separation", 3)
		chips.add_theme_constant_override("v_separation", 3)
		var stats: PackedStringArray = [AccessoryBonus.describe(def, item)]
		stats.append_array(AccessoryBonus.option_texts(item))
		for line in stats:
			chips.add_child(_chip(line))
		detail.add_child(chips)


## 옅은 테두리 카드(장착 부위·지금 효과).
func _card(content: Control) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = SectionBox.box_style(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.12))
	style.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", style)
	card.add_child(content)
	return card


## 드롭다운 항목 글자: 이름 · 기본 능력치 (+옵션 수). 전부는 아래 카드에 칩으로 보인다.
func _pick_text(def: AccessoryData, item: Dictionary) -> String:
	var text: String = def.label_text() + " · " + AccessoryBonus.describe(def, item)
	if not item["opts"].is_empty():
		text += " " + tr("ACC_MORE_OPTS") % item["opts"].size()
	return text


## 작은 NEW 배지: 민트색 테두리 알약, 글자는 한 단계 작게.
func _new_badge() -> PanelContainer:
	var badge: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(new_color, 0.15)
	style.border_color = new_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 4
	style.content_margin_right = 4
	badge.add_theme_stylebox_override("panel", style)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label: Label = Label.new()
	label.text = "ACC_NEW_TAG"
	label.add_theme_font_size_override("font_size", row_font_size - 2)
	label.add_theme_color_override("font_color", new_color)
	badge.add_child(label)
	return badge
