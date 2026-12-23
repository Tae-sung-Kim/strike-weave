class_name RecordScreen
extends CanvasLayer
# 책임: 메인 화면의 기록 창. 모드 탭(위)과 무기 탭(전체·무기별) 안에서 상위 판 기록(깬 단계·시간·처치·무기·시련·날짜)을 보여 준다. 순서와 개수는 RunRecords, 저장은 SaveManager. open()으로 열고 닫으면 closed. Esc = 닫기.

signal closed

## 무기 이름을 찾는 목록(RunData.weapons).
@export var run: RunData
@export var font_size: int = 11
@export var win_color: Color = Color(1.0, 0.85, 0.3)
@export var first_color: Color = Color(1.0, 0.9, 0.55)

var _tabs: ListTabs = ListTabs.new()
## 무기 탭: 첫 탭은 전체, 그 뒤는 run.weapons 순서.
var _weapon_tabs: ListTabs = ListTabs.new()

@onready var list: VBoxContainer = $Root/Panel/Scroll/Margin/List
@onready var close_button: Button = $Root/Panel/Close
@onready var scroll: ScrollContainer = $Root/Panel/Scroll


func _ready() -> void:
	UiSkin.header($Root/Panel/Title)
	PadScroll.attach(scroll)
	UiSkin.frame($Root/Back)
	hide()
	close_button.pressed.connect(close)
	var keys: Array[String] = []
	# 무한 모드는 단계별 시간 기록이 없어 탭을 두지 않는다.
	for mode in _tab_modes():
		keys.append(mode.display_name)
	_tabs.setup(keys, font_size)
	_tabs.changed.connect(func(_i: int) -> void: _redraw())
	$Root/Panel.add_child(_tabs)
	$Root/Panel.move_child(_tabs, 1)
	var weapon_keys: Array[String] = ["RECORD_ALL_WEAPONS"]
	if run != null:
		for w in run.weapons:
			weapon_keys.append(w.display_name)
	_weapon_tabs.setup(weapon_keys, font_size)
	_weapon_tabs.changed.connect(func(_i: int) -> void: _redraw())
	$Root/Panel.add_child(_weapon_tabs)
	$Root/Panel.move_child(_weapon_tabs, 2)


func open() -> void:
	_tabs.reset()
	_weapon_tabs.reset()
	_redraw()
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


func _redraw() -> void:
	for i in range(list.get_child_count() - 1, -1, -1):
		var old: Node = list.get_child(i)
		list.remove_child(old)
		old.queue_free()
	var modes: Array[GameMode] = _tab_modes()
	var mode: GameMode = modes[clampi(_tabs.current_tab, 0, modes.size() - 1)]
	var records: Array = SaveManager.records(_list_key(mode))
	if records.is_empty():
		list.add_child(UiSkin.empty_hint(tr("RECORDS_EMPTY"), font_size))
		return
	for i in records.size():
		list.add_child(_row_card(i, records[i], mode.stage_spec != null))


## 기록 한 줄을 둥근 카드로 만든다: 순위, 깬 단계(금색), 시간, 처치, 무기, 시련(기본이 아니면 강조), 날짜(오른쪽, 흐리게). 1등은 금빛 테두리.
func _row_card(rank: int, entry: Dictionary, is_stage_mode: bool) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.17) if rank % 2 == 0 else Color(0.1, 0.1, 0.145)
	style.border_color = Color(0.7, 0.55, 0.25) if rank == 0 else Color(0.25, 0.25, 0.34)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(0)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	card.add_theme_stylebox_override("panel", style)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var progress: String = tr("RECORD_UNIT_STAGE" if is_stage_mode else "RECORD_UNIT_BOSS") % entry["progress"]
	var tier_text: String = tr("RECORD_TIER_BASE") if entry["tier"] == 0 else tr("RECORD_TIER" if is_stage_mode else "RECORD_TIER_RUSH") % entry["tier"]
	var medal: Color = first_color if rank == 0 else Color(0.6, 0.6, 0.68)
	row.add_child(_cell("#%d" % (rank + 1), 26.0, medal))
	row.add_child(_cell(progress, 62.0, win_color if entry["victory"] else Color.WHITE))
	row.add_child(_cell(RunRecords.time_text(entry["time"]), 46.0, Color.WHITE))
	row.add_child(_cell(tr("RECORD_KILLS") % entry["kills"], 62.0, Color(0.85, 0.85, 0.9)))
	var weapon: Label = _cell(_weapon_name(entry["weapon"]), 0.0, Color(0.7, 0.85, 1.0))
	weapon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(weapon)
	row.add_child(_cell(tier_text, 50.0, Color(0.7, 0.7, 0.75) if entry["tier"] == 0 else Color(1.0, 0.65, 0.4)))
	var date: Label = _cell(entry["date"], 72.0, Color(0.55, 0.55, 0.62))
	date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(date)
	return card


func _cell(text: String, width: float, color: Color) -> Label:
	var label: Label = _label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = width
	return label


## 지금 탭의 기록 목록 키: 전체 탭이면 모드, 무기 탭이면 모드#무기.
func _list_key(mode: GameMode) -> String:
	var tab: int = _weapon_tabs.current_tab
	if tab <= 0 or run == null or tab > run.weapons.size():
		return mode.display_name
	return RunRecords.weapon_key(mode.display_name, String(run.weapons[tab - 1].id))


## 기록 한 줄 글자. 단계 모드는 "깬 단계", 그 밖은 "보스 N"(깬 보스 수), 그 뒤에 그 단계를 깬 시간.
func row_text(entry: Dictionary, is_stage_mode: bool) -> String:
	var progress: String = tr("RECORD_UNIT_STAGE" if is_stage_mode else "RECORD_UNIT_BOSS") % entry["progress"]
	var tier: String = tr("RECORD_TIER_BASE") if entry["tier"] == 0 else tr("RECORD_TIER" if is_stage_mode else "RECORD_TIER_RUSH") % entry["tier"]
	var win: String = "  ·  " + tr("RECORD_WIN") if entry["victory"] else ""
	return tr("RECORD_ROW") % [progress, RunRecords.time_text(entry["time"]), entry["kills"], _weapon_name(entry["weapon"]), tier, entry["date"], win]


func _weapon_name(id: String) -> String:
	if run != null:
		for w in run.weapons:
			if String(w.id) == id:
				return tr(w.display_name)
	return id


func _label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## 기록 탭에 보일 모드(무한 모드 제외).
func _tab_modes() -> Array[GameMode]:
	var out: Array[GameMode] = []
	for m in RunManager.MODES:
		if not m.endless:
			out.append(m)
	return out
