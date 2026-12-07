class_name EquipScreen
extends CanvasLayer
# 책임: 메인 화면의 장착 창. 스킬 칸(Q/W/E/R/F)을 고르고 해금한 스킬과 보관한 룬을 영구 장착한다(규칙은 LoadoutSetup, 저장은 SaveManager).
# 줄은 코드로 만든다. open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

@export var run: RunData
## 글자는 모두 번역 키(translations/strings.csv).
@export var currency_format: String = "MENU_CURRENCY"
@export var empty_text: String = "EQUIP_EMPTY"
@export var no_rune_text: String = "EQUIP_NO_RUNE"
@export var rune_format: String = "EQUIP_RUNE_ROW"
@export var skill_format: String = "%s · %s"
@export var slot_size: Vector2 = Vector2(84, 44)
@export var row_height: float = 18.0
@export var swatch_size: Vector2 = Vector2(8, 8)
@export var font_size: int = 11
@export var selected_modulate: Color = Color(1.4, 1.3, 1.0)
@export var dim_color: Color = Color(0.55, 0.55, 0.6)

var _entries: Array = []
var _selected: int = 0
var _banner: WeaponBanner = WeaponBanner.new()

@onready var currency_label: Label = $Root/Panel/Currency
@onready var slot_row: HBoxContainer = $Root/Panel/Slots
@onready var skill_list: VBoxContainer = $Root/Panel/Columns/Skills/Scroll/List
@onready var rune_list: VBoxContainer = $Root/Panel/Columns/Runes
@onready var close_button: Button = $Root/Panel/Close


func _ready() -> void:
	hide()
	close_button.pressed.connect(close)
	$Root/Panel.add_child(_banner)
	$Root/Panel.move_child(_banner, 0)
	_banner.take_label(currency_label)


func open() -> void:
	_entries = LoadoutSetup.fit(SaveManager.get_loadout(), Player.SKILL_ACTIONS.size())
	_selected = 0
	_refresh()
	show()
	close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	currency_label.text = tr(currency_format) % SaveManager.get_currency()
	_banner.refresh()
	var skills: Array[SkillData] = _skills()
	var stash: Dictionary = SaveManager.stash_runes()
	_clear(slot_row, 0)
	for i in _entries.size():
		slot_row.add_child(_make_slot(i, skills))
	_clear(skill_list, 0)
	for s in skills:
		skill_list.add_child(_make_skill_row(s))
	_clear(rune_list, 1)
	rune_list.add_child(_make_no_rune_row())
	for r in LoadoutSetup.all_runes(run):
		if stash.get(String(r.id), 0) > 0:
			rune_list.add_child(_make_rune_row(r, stash))


## 해금한 스킬만(장착할 수 있는 것).
func _skills() -> Array[SkillData]:
	return LoadoutSetup.usable(SkillUnlock.available(LoadoutSetup.all_skills(run), SaveManager.unlocked_skill_ids()), RunManager.weapon_type())


func _find_skill(skills: Array[SkillData], id: String) -> SkillData:
	for s in skills:
		if String(s.id) == id:
			return s
	return null


func _make_slot(i: int, skills: Array[SkillData]) -> Button:
	var skill: SkillData = _find_skill(skills, _entries[i]["skill"])
	var name_text: String = tr(empty_text) if skill == null else tr(skill.display_name)
	var button: Button = Button.new()
	button.custom_minimum_size = slot_size
	button.text = "%s\n%s" % [_key_text(Player.SKILL_ACTIONS[i]), name_text]
	button.add_theme_font_size_override("font_size", font_size)
	if skill != null and _entries[i]["rune"] != "":
		var rune: ElementData = _find_rune(_entries[i]["rune"])
		if rune != null:
			button.text += "\n" + tr(rune.display_name)
	if i == _selected:
		button.modulate = selected_modulate
	button.pressed.connect(_on_slot_pressed.bind(i))
	return button


func _find_rune(id: String) -> ElementData:
	for r in LoadoutSetup.all_runes(run):
		if String(r.id) == id:
			return r
	return null


## 스킬 줄: 색 네모 + 이름·태그 + 버튼. 이미 장착한 스킬은 어두운 글자로 칸 번호를 붙인다.
func _make_skill_row(skill: SkillData) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = swatch_size
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = skill.color()
	row.add_child(swatch)
	var button: Button = Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = row_height
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.add_theme_font_size_override("font_size", font_size)
	var at: int = _slot_of(String(skill.id))
	var prefix: String = "[%s] " % _key_text(Player.SKILL_ACTIONS[at]) if at >= 0 else ""
	button.text = prefix + skill_format % [tr(skill.display_name), skill.tag_text(" ")]
	if at >= 0:
		button.modulate = dim_color
	button.pressed.connect(_on_skill_pressed.bind(skill))
	row.add_child(button)
	return row


func _slot_of(skill_id: String) -> int:
	for i in _entries.size():
		if _entries[i]["skill"] == skill_id:
			return i
	return -1


func _make_no_rune_row() -> Button:
	var button: Button = Button.new()
	button.text = tr(no_rune_text)
	button.custom_minimum_size.y = row_height
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(_on_rune_pressed.bind(""))
	return button


## 룬 줄: 이름 × (남은 개수). 이 칸 말고 다른 칸이 쓰는 만큼은 뺀다. 남지 않으면 꺼진다.
func _make_rune_row(rune: ElementData, stash: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = swatch_size
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = rune.color
	row.add_child(swatch)
	var left: int = LoadoutSetup.rune_available(_entries, _selected, String(rune.id), stash)
	var button: Button = Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = row_height
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", font_size)
	button.text = tr(rune_format) % [tr(rune.display_name), left]
	button.disabled = left <= 0 or _entries[_selected]["skill"] == ""
	button.pressed.connect(_on_rune_pressed.bind(String(rune.id)))
	row.add_child(button)
	return row


func _on_slot_pressed(i: int) -> void:
	_selected = i
	_refresh()


## 고른 칸에 스킬을 끼운다. 이미 그 칸에 있는 스킬을 다시 누르면 비운다.
func _on_skill_pressed(skill: SkillData) -> void:
	var id: String = String(skill.id)
	_entries = LoadoutSetup.equip_skill(_entries, _selected, "" if _entries[_selected]["skill"] == id else id)
	_save_and_refresh()


func _on_rune_pressed(rune_id: String) -> void:
	_entries = LoadoutSetup.equip_rune(_entries, _selected, rune_id, SaveManager.stash_runes())
	_save_and_refresh()


func _save_and_refresh() -> void:
	if not SaveManager.set_loadout(_entries):
		_entries = LoadoutSetup.fit(SaveManager.get_loadout(), Player.SKILL_ACTIONS.size())  # 저장 실패면 화면도 저장된 쪽으로 되돌린다
	_refresh()


## 헤더(첫 줄)를 두고 지운다. keep = 남길 앞쪽 자식 수.
func _clear(list: Container, keep: int) -> void:
	for i in range(list.get_child_count() - 1, keep - 1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()


func _key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null:
			return key_event.as_text_physical_keycode()
	return ""
