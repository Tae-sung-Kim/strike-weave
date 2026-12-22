class_name LookGearPage
extends VBoxContainer
# 책임: 외형 창의 "장신구" 탭. 위: 부위(귀걸이·반지·팔찌)마다 가진 낱개를 드롭다운으로 골라 장착(적용 때 저장).
# 보관함(목록·판매·조합)은 LookStoragePage(외형 창의 보관함 탭에서 이 노드가 보여 준다).
# 낱개마다 기본 능력치와 추가 옵션 수치가 다르다(AccessoryItems). 바뀌면 changed.

signal changed
## 조합으로 새 낱개를 만들었다(외형 창이 결과 창을 띄운다).
signal fused(item: Dictionary)

@export var run: RunData
@export var title_color: Color = Color(1, 0.86, 0.5)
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
## 보관함 화면.
var storage: LookStoragePage = LookStoragePage.new()
var _built: bool = false
## 장착 화면(부위 카드·지금 효과). 보관함 탭에서는 숨긴다.
var _equip_part: Array[Control] = []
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
	storage.run = run
	storage.visible = false
	storage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	storage.changed.connect(_on_storage_changed)
	storage.fused.connect(func(item: Dictionary) -> void: fused.emit(item))
	add_child(storage)
	_built = true


## 장착 화면 또는 보관함 화면만 보인다(보관함은 높이를 다 써서 목록이 많이 보이게).
func show_storage(on: bool) -> void:
	for c in _equip_part:
		c.visible = not on
	storage.visible = on


## 저장된 장착을 불러와 목록을 새로 만든다(창을 열 때).
func load_from_save() -> void:
	_pending = SaveManager.get_equipped_accessories().duplicate()
	storage.reset()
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
	_refresh_storage()
	changed.emit()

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
		for it in LookStoragePage.items_of(run.accessories, slot):
			uids.append(int(it["uid"]))
			pick.add_item(_pick_text(AccessoryBonus.find(run.accessories, it["id"]), it))
			if int(it["uid"]) == current:
				pick.select(uids.size())
		_uids[slot] = uids
		if not uids.has(current):
			_pending[key] = 0
			pick.select(0)
	_refresh_summary()
	_refresh_storage()


func _refresh_summary() -> void:
	# 같은 능력치는 더해서 한 번만 보인다(예: 이동 속도 세 개 → 하나).
	var lines: PackedStringArray = AccessoryBonus.total_texts(run.accessories, SaveManager.get_accessory_items(), _pending)
	for c in _summary.get_children():
		_summary.remove_child(c)
		c.queue_free()
	if lines.is_empty():
		lines.append(tr("ACC_NO_EFFECT"))
	for line in lines:
		_summary.add_child(UiSkin.chip(line, chip_color, chip_bg, row_font_size))
	_refresh_details()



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
			var none: Label = Label.new()
			none.text = "ACC_NONE"
			none.add_theme_font_size_override("font_size", row_font_size)
			none.modulate = Color(1, 1, 1, 0.4)
			detail.add_child(none)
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
			chips.add_child(UiSkin.chip(line, chip_color, chip_bg, row_font_size))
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



func _refresh_storage() -> void:
	storage.pending = _pending
	storage.refresh()


## 보관함에서 팔거나 조합해 낱개가 바뀌었다: 드롭다운·카드를 다시 만든다.
func _on_storage_changed() -> void:
	_refresh()
	changed.emit()
