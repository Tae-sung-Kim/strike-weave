class_name LookStoragePage
extends VBoxContainer
# 책임: 외형 창 "보관함" 탭. 부위 하나를 골라 낱개 목록(두 줄: 이름 / 능력치)을 보고, 팔거나(바로 저장)
# 같은 부위 3개를 골라 확인 창을 거쳐 조합한다(바로 저장). 방금 조합한 낱개는 민트 NEW 배지와 왼쪽 띠.
# 장착 중(저장된 것·장신구 탭에서 고르는 중인 것)은 고를 수도 팔 수도 없다. 낱개가 바뀌면 changed, 조합하면 fused.

signal changed
signal fused(item: Dictionary)

@export var list_height: float = 72.0
@export var row_font_size: int = 9
## 방금 조합한 낱개 표시 색(배지·왼쪽 띠).
@export var new_color: Color = Color(0.45, 0.95, 0.75)

var run: RunData
## 장신구 탭에서 고르는 중인 장착(부위 키 → uid). 장착 중 표시에 쓴다.
var pending: Dictionary = {}
## 조합 전에 묻는 확인 창(외형 창이 넣어 준다. 없으면 묻지 않고 바로 조합).
var confirm: ConfirmDialog
var _new_uid: int = 0
var _manage_slot: int = 0
var _slot_buttons: Array[Button] = []
var _count_label: Label = Label.new()
var _list: VBoxContainer = VBoxContainer.new()
var _picked: Array = []
var _fuse_button: Button = Button.new()
var _message: Label = Label.new()
var _built: bool = false


## 부위의 낱개들(좋은 순: 보스 전리품 → 옵션 많은 순 → 기본 수치 높은 순).
static func items_of(defs: Array[AccessoryData], slot: int) -> Array:
	var out: Array = []
	for it in SaveManager.get_accessory_items():
		var def: AccessoryData = AccessoryBonus.find(defs, it["id"])
		if def != null and def.slot == slot:
			out.append(it)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: bool = AccessoryBonus.find(defs, a["id"]).boss_trophy
		var tb: bool = AccessoryBonus.find(defs, b["id"]).boss_trophy
		if ta != tb:
			return ta
		if a["opts"].size() != b["opts"].size():
			return a["opts"].size() > b["opts"].size()
		return a["roll"] > b["roll"])
	return out


func _ready() -> void:
	add_theme_constant_override("separation", 4)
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
	_built = true


## 창을 열 때: 고른 재료·글자·NEW 표시를 지운다("NEW"는 창을 다시 열 때까지만).
func reset() -> void:
	_picked.clear()
	_message.text = ""
	_new_uid = 0


## 목록: 낱개마다 조합 선택 칸(이름·수치)과 판매 버튼.
func refresh() -> void:
	if not _built:
		return
	for i in _slot_buttons.size():
		_slot_buttons[i].button_pressed = i == _manage_slot
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var rules: AccessoryRules = AccessoryBonus.RULES
	_count_label.text = tr("ACC_COUNT") % [SaveManager.get_accessory_items().size(), rules.max_items]
	var items: Array = items_of(run.accessories, _manage_slot)
	if items.is_empty():
		var empty: Label = Label.new()
		empty.text = "ACC_LIST_EMPTY"
		empty.modulate = Color(1, 1, 1, 0.6)
		_list.add_child(empty)
	for it in items:
		_list.add_child(_make_row(it))
	_update_fuse_button()


func _make_row(it: Dictionary) -> PanelContainer:
	var uid: int = int(it["uid"])
	var def: AccessoryData = AccessoryBonus.find(run.accessories, it["id"])
	var worn: bool = SaveManager.acc.is_equipped(uid) or pending.values().has(uid)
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
	# 두 줄: 이름(+장착 중·NEW) / 능력치(흐리게).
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
	return card


func _row_label(value: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", row_font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 60.0
	return label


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


## 작은 NEW 배지: 민트색 테두리 알약, 글자는 한 단계 작게.
func _new_badge() -> PanelContainer:
	var badge: PanelContainer = UiSkin.chip("ACC_NEW_TAG", new_color, Color(new_color, 0.15), row_font_size - 2)
	var style: StyleBoxFlat = badge.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = new_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return badge


func _on_manage_slot(slot: int) -> void:
	_manage_slot = slot
	_picked.clear()
	_message.text = ""
	refresh()


## 줄을 누르면 조합 재료로 고르거나 뺀다.
func _on_row_pressed(uid: int, card: PanelContainer) -> void:
	if _picked.has(uid):
		_picked.erase(uid)
	else:
		_picked.append(uid)
	card.add_theme_stylebox_override("panel", _row_style(_picked.has(uid), uid == _new_uid))
	_update_fuse_button()


func _update_fuse_button() -> void:
	var rules: AccessoryRules = AccessoryBonus.RULES
	_fuse_button.text = tr("ACC_FUSE") % [_picked.size(), rules.fuse_count, rules.fuse_cost]
	_fuse_button.disabled = not SaveManager.acc.can_fuse(_picked, run.accessories)


func _on_sell(uid: int) -> void:
	var got: int = SaveManager.acc.sell(uid, run.accessories)
	if got > 0:
		SaveManager.save()
		_picked.erase(uid)
		_message.text = tr("ACC_SOLD") % got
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
	changed.emit()
	fused.emit(made)
