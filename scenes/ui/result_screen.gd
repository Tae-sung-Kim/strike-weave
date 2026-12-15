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

@export var pop_time: float = 0.18
@export var pop_from_scale: float = 0.9
## 숫자가 0부터 세어 올라가는 시간(초, 팝 뒤에 시작).
@export var count_time: float = 0.8

var _pop_tween: Tween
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
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	Events.run_result_ready.connect(_on_run_result_ready)
	retry_button.pressed.connect(Events.retry_requested.emit)
	menu_button.pressed.connect(Events.main_menu_requested.emit)


func _on_run_result_ready(result: Dictionary) -> void:
	var victory: bool = result["victory"]
	title.text = tr(result["end_text"] if result["end_text"] != "" else (victory_text if victory else defeat_text))
	title.add_theme_color_override("font_color", victory_color if victory or result["end_text"] != "" else defeat_color)
	_result = result
	_body_template = tr(body_format)
	_show_count(0.0)
	show()
	_pop_in()
	_count_up()
	retry_button.grab_focus()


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
	var reward: int = roundi(_result["reward"] * t)
	var base_currency: int = _result["currency"] - _result["reward"]
	var tier_line: String = tr(tier_base_text) if _result["tier"] == 0 else tr(tier_format) % _result["tier"]
	if _result["tier_unlocked"]:
		tier_line += "\n" + tr(tier_unlocked_text)
	var record_line: String = record_block()
	if _result["result_format"] != "":
		body.text = record_line + tr(_result["result_format"]) % [roundi(_result["cleared"] * t), _result["total_waves"], NumberFormat.group(reward), NumberFormat.group(base_currency + reward)]
		return
	body.text = record_line + tier_line + "\n\n" + _body_template % [roundi(_result["wave"] * t), _result["total_waves"], roundi(_result["kills"] * t), NumberFormat.group(reward), NumberFormat.group(base_currency + reward)]


## 결과 위쪽 기록 글자: 신기록!(있으면), 이번 판에 새로 생기거나 갱신된 단계 기록들, 없으면 마지막으로 깬 단계와 시간. 깬 단계가 없으면 빈 글자.
func record_block() -> String:
	var lines: PackedStringArray = []
	if _result.get("new_best", false):
		lines.append(tr(new_record_text))
	var unit: String = _result.get("record_unit", "RECORD_UNIT_STAGE")
	for hit: Array in _result.get("record_hits", []):
		lines.append(tr("RESULT_RECORD_HIT") % [tr(unit) % hit[0], RunRecords.time_text(hit[1])])
	var last: Array = _result.get("last_clear", [0, -1.0])
	if lines.is_empty() or _result.get("record_hits", []).is_empty():
		if last[0] > 0:
			lines.append(tr("RESULT_LAST_CLEAR") % [tr(unit) % last[0], RunRecords.time_text(last[1])])
	return "\n".join(lines) + "\n\n" if not lines.is_empty() else ""

## 제목 밑 가로 구분선(다른 창과 같은 모양).
func _add_title_rule(at: Vector2, width: float) -> void:
	var rule: HSeparator = SectionBox.divider()
	rule.position = at
	rule.size.x = width
	$Root.add_child(rule)
