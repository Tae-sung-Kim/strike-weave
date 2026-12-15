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


func _ready() -> void:
	hide()
	close_button.pressed.connect(close)
	var keys: Array[String] = []
	for mode in RunManager.MODES:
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
	var mode: GameMode = RunManager.MODES[clampi(_tabs.current_tab, 0, RunManager.MODES.size() - 1)]
	var records: Array = SaveManager.records(_list_key(mode))
	if records.is_empty():
		list.add_child(_label(tr("RECORDS_EMPTY"), Color(0.6, 0.6, 0.68)))
		return
	for i in records.size():
		list.add_child(_label(row_text(records[i], i, mode.stage_spec != null), first_color if i == 0 else Color.WHITE))


## 지금 탭의 기록 목록 키: 전체 탭이면 모드, 무기 탭이면 모드#무기.
func _list_key(mode: GameMode) -> String:
	var tab: int = _weapon_tabs.current_tab
	if tab <= 0 or run == null or tab > run.weapons.size():
		return mode.display_name
	return RunRecords.weapon_key(mode.display_name, String(run.weapons[tab - 1].id))


## 기록 한 줄 글자. 단계 모드는 "깬 단계", 그 밖은 "보스 N"(깬 보스 수), 그 뒤에 그 단계를 깬 시간.
func row_text(entry: Dictionary, index: int, is_stage_mode: bool) -> String:
	var progress: String = tr("RECORD_UNIT_STAGE" if is_stage_mode else "RECORD_UNIT_BOSS") % entry["progress"]
	var tier: String = tr("RECORD_TIER_BASE") if entry["tier"] == 0 else tr("RECORD_TIER") % entry["tier"]
	var win: String = "  ·  " + tr("RECORD_WIN") if entry["victory"] else ""
	return tr("RECORD_ROW") % [index + 1, progress, RunRecords.time_text(entry["time"]), entry["kills"], _weapon_name(entry["weapon"]), tier, entry["date"], win]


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
