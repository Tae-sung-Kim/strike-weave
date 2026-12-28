extends CanvasLayer
# 책임: 판 결과(승패, 웨이브, 처치, 레벨, 재화)를 보여 주고 다시 하기·메인으로를 알린다. 멈춘 동안 동작한다.

## 글자는 번역 키(translations/strings.csv).
@export var victory_text: String = "RESULT_VICTORY"
@export var defeat_text: String = "RESULT_DEFEAT"
@export var victory_color: Color = Color(1.0, 0.85, 0.3)
@export var defeat_color: Color = Color(1.0, 0.4, 0.4)
## 순서: 웨이브, 전체 웨이브, 처치, 레벨, 얻은 재화, 보유 재화.
@export var body_format: String = "RESULT_BODY"
## 시련 줄과 새 단계가 열렸을 때 줄(번역 키). 단계 줄 순서: 단계 번호.
@export var tier_base_text: String = "TIER_BASE"
@export var tier_format: String = "RESULT_TIER"
@export var tier_unlocked_text: String = "RESULT_TIER_UNLOCKED"
## 판 기록 1등(신기록)일 때 본문 맨 위 줄.
@export var new_record_text: String = "RESULT_NEW_RECORD"
## 결과 본문에 보일 기록 갱신 줄 수(넘으면 앞쪽은 개수로 줄인다).
@export var max_record_lines: int = 2

@export var body_line_spacing: int = 6
## 본문 상자가 있을 수 있는 영역(제목 줄 아래 ~ 단추 위)의 위쪽 y와 높이, 상자 최소 높이.
@export var body_area_top: float = 90.0
@export var body_area_height: float = 186.0
@export var body_min_height: float = 90.0
@export var button_width: float = 92.0
@export var pop_time: float = 0.18
@export var pop_from_scale: float = 0.9
## 숫자가 0부터 세어 올라가는 시간(초, 팝 뒤에 시작).
@export var count_time: float = 0.8
## 판 요약 칸 폭과 결과 창과의 간격. 둘을 합쳐 화면 가운데에 오게 결과 창을 왼쪽으로 옮긴다.
@export var summary_width: float = 196.0
@export var summary_gap: float = 8.0

var _pop_tween: Tween
var _body_back: Panel
var _summary: RunSummary = RunSummary.new()
var _count_tween: Tween
var _result: Dictionary = {}
## 세는 동안 매 프레임 번역하지 않게 한 번 받아 둔다.
var _body_template: String = ""

@onready var root: Control = $Root
@onready var title: Label = $Root/Title
@onready var body: Label = $Root/Body
@onready var retry_button: Button = $Root/Buttons/Retry
@onready var menu_button: Button = $Root/Buttons/Menu


func _ready() -> void:
	_add_title_rule(Vector2(220, 80), 200.0)
	_decorate()
	_place_summary()
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.run_result_ready.connect(_on_run_result_ready)
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(Events.main_menu_requested.emit)


func _on_run_result_ready(result: Dictionary) -> void:
	var victory: bool = result["victory"]
	title.text = tr(result["end_text"] if result["end_text"] != "" else (victory_text if victory else defeat_text))
	title.add_theme_color_override("font_color", victory_color if victory or result["end_text"] != "" else defeat_color)
	# 무한 모드는 늘 쓰러져 끝나므로 신기록이면 제목으로 크게 알린다.
	if result.get("endless_new_best", false):
		title.text = tr(new_record_text)
	_result = result
	# 일시정지에서 나간 무한 모드: 고른 곳(다시 하기·메인으로)으로 가는 확인 단추 하나만.
	var after: StringName = result.get("after", &"")
	menu_button.visible = after == &""
	retry_button.text = "RESULT_OK" if after != &"" else "RETRY"
	_body_template = tr(body_format)
	_summary.refresh()
	_show_count(0.0)
	show()
	_pop_in()
	_count_up()
	retry_button.grab_focus()


func _on_retry_pressed() -> void:
	if _result.get("after", &"") == &"menu":
		Events.main_menu_requested.emit()
	else:
		Events.retry_requested.emit()


## 본문을 어두운 안쪽 상자에 넣고 줄 간격을 넓혀 읽기 쉽게 하며, 단추를 조금 키운다(.tscn은 그대로).
func _decorate() -> void:
	var back: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = Color(0.06, 0.06, 0.09, 0.9)
	style.border_color = Color(0.45, 0.38, 0.25, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	back.add_theme_stylebox_override("panel", style)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.position = Vector2(body.position.x - 4.0, body.position.y - 4.0)
	back.size = Vector2(body.size.x + 8.0, body.size.y + 8.0)
	root.add_child(back)
	_body_back = back
	root.move_child(back, body.get_index())
	body.add_theme_constant_override("line_spacing", body_line_spacing)
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for button: Button in [retry_button, menu_button]:
		button.custom_minimum_size = Vector2(button_width, 28.0)


## 결과 창 오른쪽에 판 요약 칸을 붙인다(높이는 결과 창과 같게).
func _place_summary() -> void:
	var frame: Control = $Root/Frame
	for node: Control in root.get_children():
		if node.name != &"Dim":
			node.position.x -= (summary_width + summary_gap) / 2.0
	_summary.position = Vector2(frame.position.x + frame.size.x + summary_gap, frame.position.y)
	_summary.custom_minimum_size = Vector2(summary_width, frame.size.y)
	root.add_child(_summary)


## 패널이 작고 흐리게 시작해 커지며 나타난다(멈춤 중에도 돈다).
func _pop_in() -> void:
	_pop_tween = UiPop.play(self, root, _pop_tween, pop_from_scale, pop_time)


## 웨이브·처치·레벨·얻은 재화가 0부터 함께 올라간다. 전체 웨이브와 보유 재화(얻기 전 + 오른 만큼)는 같이 맞춘다.
func _count_up() -> void:
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
	_count_tween = create_tween()
	_count_tween.tween_interval(pop_time)
	_count_tween.tween_method(_show_count, 0.0, 1.0, count_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _show_count(t: float) -> void:
	_show_count_text(t)
	body.text += quest_line()
	_fit_body.call_deferred()


func _show_count_text(t: float) -> void:
	var reward: int = roundi(_result["reward"] * t)
	var base_currency: int = _result["currency"] - _result["reward"]
	var tier_line: String = tr(tier_base_text) if _result["tier"] == 0 else tr(tier_format if RunManager.mode().stage_spec != null else tier_format + "_RUSH") % _result["tier"]
	if _result["tier_unlocked"]:
		tier_line += "\n" + tr(tier_unlocked_text)
	if _result.get("endless", false):
		body.text = tr(_result["result_format"]) % [roundi(_result["cleared"] * t), _result["total_waves"], endless_block(), NumberFormat.group(reward), NumberFormat.group(base_currency + reward)]
		return
	var record_line: String = record_block()
	if _result["result_format"] != "":
		body.text = record_line + tr(_result["result_format"]) % [roundi(_result["cleared"] * t), _result["total_waves"], NumberFormat.group(reward), NumberFormat.group(base_currency + reward)]
		return
	body.text = record_line + tier_line + "\n\n" + _body_template % [roundi(_result["wave"] * t), _result["total_waves"], roundi(_result["kills"] * t), NumberFormat.group(reward), NumberFormat.group(base_currency + reward)]


## 의뢰 결과 한 줄(깼으면 보상, 못 깼으면 진행). 의뢰가 없던 판이면 빈 글자.
func quest_line() -> String:
	var quest: Dictionary = _result.get("quest", {})
	if quest.is_empty():
		return ""
	if quest["done"]:
		return "\n" + tr("RESULT_QUEST_DONE") % QuestDialog.reward_text(quest["reward"], RunManager.RUN)
	return "\n" + tr("RESULT_QUEST_ONGOING") % [quest["count"], quest["target"]]


## 안쪽 상자를 글자 높이에 맞추고 제목 줄과 단추 사이 가운데에 둔다(빈 칸이 크게 남지 않게).
func _fit_body() -> void:
	if _body_back == null:
		return
	var height: float = clampf(body.get_minimum_size().y + 28.0, body_min_height, body_area_height)
	_body_back.size = Vector2(body.size.x + 8.0, height)
	_body_back.position = Vector2(body.position.x - 4.0, body_area_top + (body_area_height - height) / 2.0)
	body.position.y = _body_back.position.y + 4.0
	body.size.y = height - 8.0


## 결과 위쪽 기록 글자: 신기록!(있으면), 이번 판에 새로 생기거나 갱신된 단계 기록들, 없으면 마지막으로 깬 단계와 시간. 깬 단계가 없으면 빈 글자.
func record_block() -> String:
	var lines: PackedStringArray = []
	if _result.get("new_best", false):
		lines.append(tr(new_record_text))
	var unit: String = _result.get("record_unit", "RECORD_UNIT_STAGE")
	var hits: Array = _result.get("record_hits", [])
	# 기록이 많이 갱신돼도(보스 러시 6개) 본문이 넘치지 않게 마지막 max_record_lines개만 보이고 나머지는 개수로.
	if hits.size() > max_record_lines:
		lines.append(tr("RESULT_RECORD_MORE") % (hits.size() - max_record_lines))
	for hit: Array in hits.slice(maxi(0, hits.size() - max_record_lines)):
		lines.append(tr("RESULT_RECORD_HIT") % [tr(unit) % hit[0], RunRecords.time_text(hit[1])])
	var last: Array = _result.get("last_clear", [0, -1.0])
	if lines.is_empty() or _result.get("record_hits", []).is_empty():
		if last[0] > 0:
			lines.append(tr("RESULT_LAST_CLEAR") % [tr(unit) % last[0], RunRecords.time_text(last[1])])
	return "\n".join(lines) + "\n\n" if not lines.is_empty() else ""

## 무한 모드 결과 가운데 글자: 판 시간·처치, 새로 열린 시작 지점(있으면).
func endless_block() -> String:
	var lines: PackedStringArray = [tr("RESULT_ENDLESS_STATS") % [RunRecords.time_text(_result.get("run_time", 0.0)), _result["kills"]]]
	var names: PackedStringArray = []
	for group in StageClearScreen.item_counts(_result.get("drops", [])):
		names.append(StageClearScreen.item_text(group["item"]) + ("" if group["count"] == 1 else " ×%d" % group["count"]))
	# 많으면 상자가 넘치지 않게 앞 4종만 이름으로, 나머지는 개수로.
	if names.size() > 4:
		var rest: int = names.size() - 4
		names = names.slice(0, 4)
		names.append(tr("RESULT_ITEMS_MORE") % rest)
	if not names.is_empty():
		lines.append(tr("RESULT_ENDLESS_ITEMS") % ", ".join(names))
	if _result.get("new_start", 0) > 0:
		lines.append(tr("RESULT_ENDLESS_START") % _result["new_start"])
	return "\n".join(lines)

## 제목 밑 가로 구분선(다른 창과 같은 모양).
func _add_title_rule(at: Vector2, width: float) -> void:
	var rule: HSeparator = SectionBox.divider()
	rule.position = at
	rule.size.x = width
	$Root.add_child(rule)
