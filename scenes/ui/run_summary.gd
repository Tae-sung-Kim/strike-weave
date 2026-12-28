class_name RunSummary
extends PanelContainer
# 책임: 판 요약(최고 배율, 총 대미지, 가장 많이 터뜨린 반응, 스킬별 대미지)을 세고 결과 창 옆 칸에 보여 준다.
# 아레나가 판마다 새로 만들어지므로 값은 늘 0부터 시작한다(초기화가 필요 없다).

@export var font_size: int = 10
@export var head_color: Color = Color(1, 0.86, 0.5)
@export var dim_color: Color = Color(0.7, 0.7, 0.76)

var best_combo: float = 1.0
var total: int = 0
## 반응 이름 키 → 터진 횟수.
var reactions: Dictionary = {}
## 스킬 id → {"skill": SkillData, "amount": 대미지 합}.
var skills: Dictionary = {}
var _list: VBoxContainer = VBoxContainer.new()


func _ready() -> void:
	add_theme_stylebox_override("panel", SectionBox.box_style())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override("separation", 5)
	add_child(_list)
	Events.combo_landed.connect(_on_combo_landed)
	Events.enemy_hurt.connect(_on_enemy_hurt)
	Events.reaction_seen.connect(_on_reaction_seen)
	Events.skill_damage_dealt.connect(_on_skill_damage_dealt)


func _on_combo_landed(multiplier: float, _at: Vector2) -> void:
	best_combo = maxf(best_combo, multiplier)


func _on_enemy_hurt(amount: int) -> void:
	total += amount


func _on_reaction_seen(id: String) -> void:
	reactions[id] = reactions.get(id, 0) + 1


func _on_skill_damage_dealt(amount: int, _is_boss: bool, skill: SkillData) -> void:
	var entry: Dictionary = skills.get_or_add(skill.id, {"skill": skill, "amount": 0})
	entry["amount"] += amount


## 지금까지 센 값으로 줄을 다시 만든다. 스킬은 대미지가 큰 순서, 나머지(평타·상태 이상·반응)는 한 줄로 묶는다.
func refresh() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var head: Label = _label(tr("SUMMARY_TITLE"), head_color)
	head.add_theme_font_size_override("font_size", font_size + 2)
	_list.add_child(head)
	_list.add_child(SectionBox.divider())
	if best_combo > 1.0:
		_add_row(tr("SUMMARY_BEST_COMBO"), "×" + String.num(best_combo, 2))
	_add_row(tr("SUMMARY_TOTAL"), NumberFormat.group(total))
	if not reactions.is_empty():
		var top: String = reactions.keys().reduce(func(a: String, b: String) -> String: return b if reactions[b] > reactions[a] else a)
		_add_row(tr("SUMMARY_TOP_REACTION"), "%s ×%d" % [tr(top), reactions[top]])
	_list.add_child(SectionBox.divider())
	var rest: int = total
	var entries: Array = skills.values()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["amount"] > b["amount"])
	for entry in entries:
		rest -= entry["amount"]
		_add_row((entry["skill"] as SkillData).title(), _share(entry["amount"]), (entry["skill"] as SkillData).color())
	if rest > 0:
		_add_row(tr("SUMMARY_OTHER"), _share(rest))


func _share(amount: int) -> String:
	return "%s · %d%%" % [NumberFormat.group(amount), roundi(100.0 * amount / maxi(1, total))]


func _add_row(name_text: String, value: String, color: Color = dim_color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var left: Label = _label(name_text, color)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.clip_text = true
	left.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(left)
	row.add_child(_label(value, Color.WHITE))
	_list.add_child(row)


func _label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
