class_name LookGearPage
extends VBoxContainer
# 책임: 외형 창의 "장신구" 탭. 부위(귀걸이·반지·팔찌)마다 보유한 장신구를 드롭다운으로 고르고, 지금 효과를 보여 준다.
# 고르는 동안은 저장하지 않는다(적용 때 LookScreen이 apply()). 바뀌면 changed.

signal changed

@export var run: RunData
@export var title_color: Color = Color(1, 0.86, 0.5)

var _pending: Dictionary = {}
## 부위마다 드롭다운과 그 안의 장신구(0번은 "없음").
var _dropdowns: Array[OptionButton] = []
var _items: Array[Array] = []
var _summary: Label = Label.new()
var _owned_label: Label = Label.new()
var _built: bool = false


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	for slot in AccessoryBonus.KEYS.size():
		var title: Label = Label.new()
		title.add_theme_color_override("font_color", title_color)
		title.set_meta("slot", slot)
		add_child(title)
		var pick: OptionButton = OptionButton.new()
		pick.item_selected.connect(_on_picked.bind(slot))
		add_child(pick)
		_dropdowns.append(pick)
		_items.append([])
	var effects_title: Label = Label.new()
	effects_title.add_theme_color_override("font_color", title_color)
	effects_title.set_meta("effects_title", true)
	add_child(effects_title)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.custom_minimum_size = Vector2(300, 0)
	add_child(_summary)
	_owned_label.modulate = Color(1, 1, 1, 0.6)
	add_child(_owned_label)
	_built = true


## 저장된 장착을 불러와 목록을 새로 만든다(창을 열 때).
func load_from_save() -> void:
	_pending = SaveManager.get_equipped_accessories().duplicate()
	_refresh()


func is_changed() -> bool:
	for key in AccessoryBonus.KEYS:
		if String(_pending.get(key, "")) != String(SaveManager.get_equipped_accessories().get(key, "")):
			return true
	return false


## 고른 것을 저장한다(바뀐 부위만).
func apply() -> void:
	for key in AccessoryBonus.KEYS:
		var id: String = String(_pending.get(key, ""))
		if id == String(SaveManager.get_equipped_accessories().get(key, "")):
			continue
		var acc: AccessoryData = AccessoryBonus.find(run.accessories, id)
		if acc == null:
			SaveManager.clear_equipped_accessory(key)
		else:
			SaveManager.set_equipped_accessory(acc)
	SaveManager.save()
	load_from_save()


## 고르는 중인 장신구를 캐릭터에 입힐 도형으로.
func pending_looks() -> Array[LookData]:
	return AccessoryBonus.looks(run.accessories, SaveManager.get_accessory_levels(), _pending)


func _on_picked(index: int, slot: int) -> void:
	var list: Array = _items[slot]
	_pending[AccessoryBonus.KEYS[slot]] = "" if index <= 0 or index > list.size() else String((list[index - 1] as AccessoryData).id)
	_refresh_summary()
	changed.emit()


func _refresh() -> void:
	if not _built:
		return
	var owned: Dictionary = SaveManager.get_accessory_levels()
	for child in get_children():
		if child is Label and child.has_meta("slot"):
			child.text = tr("ACC_SLOT_" + AccessoryBonus.KEYS[child.get_meta("slot")].to_upper())
		elif child is Label and child.has_meta("effects_title"):
			child.text = tr("ACC_TOTAL_TITLE")
	for slot in _dropdowns.size():
		var pick: OptionButton = _dropdowns[slot]
		pick.clear()
		pick.add_item(tr("ACC_NONE"))
		var list: Array = []
		var current: String = String(_pending.get(AccessoryBonus.KEYS[slot], ""))
		for acc in run.accessories:
			if acc.slot == slot and owned.has(String(acc.id)):
				list.append(acc)
				var level: int = owned[String(acc.id)]
				pick.add_item(tr("ACC_ITEM") % [acc.name_text(), level, AccessoryBonus.describe(acc, level)])
				if String(acc.id) == current:
					pick.select(list.size())
		_items[slot] = list
		if current == "" or pick.selected < 0:
			pick.select(0)
	var have: int = 0
	for acc in run.accessories:
		if owned.has(String(acc.id)):
			have += 1
	_owned_label.text = tr("ACC_OWNED") % [have, run.accessories.size()]
	_refresh_summary()


func _refresh_summary() -> void:
	var owned: Dictionary = SaveManager.get_accessory_levels()
	var lines: PackedStringArray = []
	for key in AccessoryBonus.KEYS:
		var acc: AccessoryData = AccessoryBonus.find(run.accessories, String(_pending.get(key, "")))
		if acc != null and owned.has(String(acc.id)):
			lines.append(AccessoryBonus.describe(acc, owned[String(acc.id)]))
	_summary.text = " · ".join(lines) if not lines.is_empty() else tr("ACC_NO_EFFECT")
