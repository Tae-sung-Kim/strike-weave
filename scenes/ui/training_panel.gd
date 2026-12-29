class_name TrainingPanel
extends CanvasLayer
# 책임: 연습장 기록 칸(왼쪽 위). 최근 몇 초의 초당 대미지, 최고 콤보 배율, 방금 이어진 스킬 순서와 배율을 보여 준다.

@export var window: float = 5.0
@export var at: Vector2 = Vector2(8, 58)
@export var width: float = 176.0
@export var refresh_time: float = 0.2
@export var good_color: Color = Color(0.55, 1.0, 0.6)
@export var bad_color: Color = Color(1.0, 0.5, 0.5)

## [시각, 대미지] 오래된 것부터.
var _hits: Array = []
var _best: float = 1.0
var _previous: SkillData
var _last: SkillData
var _slots: Array[SkillData] = []
## 마지막에 맞힌 스킬을 다시 썼다(베기 → 베기).
var _recast: bool = false
## 콤보 배율은 그 명중의 스킬 신호보다 먼저 온다. 스킬을 알 때까지 들고 있는다(1 = 없음).
var _pending: float = 1.0
var _wait: float = 0.0
var _dps_label: Label
var _best_label: Label
var _order_label: Label


func _ready() -> void:
	# 화면 가장자리를 어둡게 하는 층(1)보다 위, 일시정지 메뉴(15)보다 아래.
	layer = 2
	var panel: PanelContainer = PanelContainer.new()
	panel.position = at
	panel.custom_minimum_size = Vector2(width, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = SectionBox.box_style(Color(0.1, 0.11, 0.16, 0.85))
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	panel.add_child(column)
	_dps_label = _line(column, 12)
	_best_label = _line(column, 10)
	_order_label = _line(column, 10)
	_order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_order_label.text = "TRAINING_ORDER_HINT"
	Events.enemy_hurt.connect(_on_enemy_hurt)
	Events.combo_landed.connect(_on_combo_landed)
	Events.skill_damage_dealt.connect(_on_skill_hit)
	Events.skill_slots_changed.connect(_on_slots_changed)
	Events.skill_used.connect(_on_skill_used)
	_refresh()


func _line(column: Node, font_size: int) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	return label


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = refresh_time
		_refresh()


func _refresh() -> void:
	var now: float = RunManager.game_time()
	_hits = _hits.filter(func(hit: Array) -> bool: return now - hit[0] <= window)
	_dps_label.text = tr("TRAINING_DPS") % NumberFormat.group(roundi(dps(_hits, now, window)))
	_best_label.text = tr("TRAINING_BEST") % _best


## 최근 window초의 초당 대미지. 치기 시작한 지 window초가 안 됐으면 지난 시간으로 나눈다(최소 1초).
static func dps(hits: Array, now: float, span: float) -> float:
	if hits.is_empty():
		return 0.0
	var total: float = 0.0
	for hit in hits:
		total += hit[1]
	return total / clampf(now - hits[0][0], 1.0, span)


func _on_enemy_hurt(amount: int) -> void:
	_hits.append([RunManager.game_time(), amount])


func _on_combo_landed(multiplier: float, _at: Vector2) -> void:
	_pending = multiplier
	_best = maxf(_best, multiplier)


func _on_slots_changed(skills: Array[SkillData]) -> void:
	_slots = skills


func _on_skill_used(index: int, _cooldown: float) -> void:
	_recast = _recast or _slots[index] == _last


func _on_skill_hit(_amount: int, _is_boss: bool, skill: SkillData) -> void:
	if skill != _last or _recast:
		_previous = _last
		_last = skill
		_recast = false
	if is_equal_approx(_pending, 1.0):
		return
	var names: String = skill.title() if _previous == null else "%s → %s" % [_previous.title(), skill.title()]
	_order_label.text = "%s  ×%.1f" % [names, _pending]
	_order_label.add_theme_color_override("font_color", good_color if _pending > 1.0 else bad_color)
	_pending = 1.0
