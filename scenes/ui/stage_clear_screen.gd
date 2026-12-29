class_name StageClearScreen
extends CanvasLayer
# 책임: 단계를 깬 직후 클리어 시간과 기록을 보여 주고 "다음 단계 / 다시 도전 / 메인으로"를 고르게 한다.
# Events.stage_clear_offered를 받아 열고, 고르면 Events.stage_clear_chosen(choice)로 알린다. 게임이 멈춘 동안 동작한다(PROCESS_MODE_ALWAYS).

@export var dim_color: Color = Color(0.02, 0.02, 0.05, 0.7)
@export var title_color: Color = Color(1, 0.86, 0.5)
@export var new_record_color: Color = Color(1.0, 0.9, 0.4)
## 결과 화면 버튼과 같은 크기.
@export var button_size: Vector2 = Vector2(80, 24)
@export var loot_card_size: Vector2 = Vector2(240, 0)
@export var card_color: Color = Color(0.08, 0.08, 0.13, 0.85)
@export var card_border_color: Color = Color(0.85, 0.7, 0.4, 0.5)
@export var chip_bg: Color = Color(0.16, 0.16, 0.24)
@export var skill_chip_color: Color = Color(0.6, 0.85, 1.0)
@export var accessory_chip_color: Color = Color(1.0, 0.85, 0.55)
## 열린 뒤 이 시간(초) 동안은 선택 입력을 무시한다(연타 방지).
@export var input_guard_time: float = 0.8

var _opened_msec: int = 0
var _title: Label
var _info: Label
var _next: Button
var _retry: Button
var _menu: Button
var _reward: Label
var _parts: Label
var _quest: Label
var _keep_hint: Label
var _items_title: Label
var _items: HFlowContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 22
	_build()
	hide()
	Events.stage_clear_offered.connect(_on_offered)


func _build() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim: ColorRect = ColorRect.new()
	dim.color = dim_color
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	_title = _label(&"LabelTitle")
	_title.add_theme_color_override("font_color", title_color)
	box.add_child(_title)
	_info = _label(&"")
	box.add_child(_info)
	box.add_child(_build_loot_card())
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_next = _button("STAGE_CLEAR_NEXT", &"next")
	_retry = _button("STAGE_CLEAR_RETRY", &"retry")
	_menu = _button("TO_MENU", &"menu")
	# 메인으로·다시 도전은 왼쪽, 진행(다음 단계)은 오른쪽.
	buttons.add_child(_menu)
	buttons.add_child(_retry)
	buttons.add_child(_next)


## 이번 판 보상 카드: 재화 한 줄, 그 아래 주운 아이템 칩(같은 것은 ×N으로 묶음).
func _build_loot_card() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = loot_card_size
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = card_color
	style.border_color = card_border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	card.add_theme_stylebox_override("panel", style)
	var inner: VBoxContainer = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	card.add_child(inner)
	_reward = _label(&"")
	_reward.add_theme_color_override("font_color", title_color)
	inner.add_child(_reward)
	_parts = _small_label(Color(1, 1, 1, 0.75))
	inner.add_child(_parts)
	_quest = _small_label(Color(0.6, 0.95, 0.7))
	inner.add_child(_quest)
	_items_title = _small_label(Color(1, 1, 1, 0.55))
	inner.add_child(_items_title)
	_items = HFlowContainer.new()
	_items.alignment = FlowContainer.ALIGNMENT_CENTER
	_items.add_theme_constant_override("h_separation", 4)
	_items.add_theme_constant_override("v_separation", 4)
	inner.add_child(_items)
	_keep_hint = _small_label(Color(0.6, 0.9, 0.7, 0.7))
	inner.add_child(_keep_hint)
	return card


func _small_label(color: Color) -> Label:
	var label: Label = _label(&"")
	label.add_theme_font_size_override("font_size", 9)
	label.add_theme_color_override("font_color", color)
	return label


func _label(variation: StringName) -> Label:
	var label: Label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if variation != &"":
		label.theme_type_variation = variation
	return label


func _button(text_key: String, choice: StringName) -> Button:
	var button: Button = Button.new()
	button.text = text_key
	button.custom_minimum_size = button_size
	button.pressed.connect(_choose.bind(choice))
	button.mouse_entered.connect(button.grab_focus)
	return button


## 화면에 보일 글자(순수 계산): 제목, 안내 줄들. info = {stage, unit, time, best, new_record}.
static func lines(info: Dictionary, unit_format: String, time_format: String, best_format: String, new_text: String) -> Array[String]:
	var out: Array[String] = [unit_format % info["stage"]]
	out.append(time_format % RunRecords.time_text(info["time"]))
	out.append(best_format % RunRecords.time_text(info["best"]))
	if info["new_record"]:
		out.append(new_text)
	return out


func _on_offered(info: Dictionary) -> void:
	_opened_msec = Time.get_ticks_msec()
	var text: Array[String] = lines(info, tr("STAGE_CLEAR_TITLE"), tr("STAGE_CLEAR_TIME"), tr("STAGE_CLEAR_BEST"), tr("STAGE_CLEAR_NEW"))
	_title.text = text[0]
	_info.text = "\n".join(text.slice(1))
	_info.add_theme_color_override("font_color", new_record_color if info["new_record"] else Color.WHITE)
	_fill_loot(info)
	_next.text = "STAGE_CLEAR_NEXT"
	_retry.text = "STAGE_CLEAR_RETRY"
	_menu.text = "TO_MENU"
	show()
	_next.grab_focus()


func _fill_loot(info: Dictionary) -> void:
	var reward: int = info.get("reward", 0)
	var owned: int = info.get("currency", 0)
	_reward.text = tr("STAGE_CLEAR_REWARD") % [NumberFormat.group(reward), NumberFormat.group(owned), NumberFormat.group(owned + reward)]
	_parts.text = "  ·  ".join(reward_parts(info, tr("STAGE_CLEAR_PART_KILLS"), tr("STAGE_CLEAR_PART_STAGES"), tr("STAGE_CLEAR_PART_FIRST"), tr("STAGE_CLEAR_PART_QUEST")))
	var quest: Dictionary = info.get("quest", {})
	_quest.visible = not quest.is_empty()
	if not quest.is_empty():
		_quest.text = tr("STAGE_CLEAR_QUEST") % quest["label"]
	for child in _items.get_children():
		child.queue_free()
	var groups: Array[Dictionary] = item_counts(info.get("drops", []))
	_items_title.text = "STAGE_CLEAR_ITEMS"
	_items_title.visible = not groups.is_empty()
	_items.visible = not groups.is_empty()
	_keep_hint.text = "STAGE_CLEAR_KEEP_HINT" if groups.is_empty() else "STAGE_CLEAR_KEEP_HINT_ITEMS"
	for group in groups:
		var text: String = item_text(group["item"]) + ("" if group["count"] == 1 else " ×%d" % group["count"])
		_items.add_child(UiSkin.chip(text, _item_color(group["item"]), chip_bg, 10))


## 재화 내역 줄(순수 계산): 처치, 단계 보상, 첫 클리어 보너스, 의뢰. 0인 것은 뺀다. 합이 reward와 같다.
static func reward_parts(info: Dictionary, kills_format: String, stages_format: String, first_format: String, quest_format: String = "%s") -> Array[String]:
	var kills: int = info.get("kill_reward", 0)
	var first: int = info.get("first_bonus", 0)
	var quest: int = info.get("quest_reward", 0)
	var stages: int = int(info.get("reward", 0)) - kills - first - quest
	var out: Array[String] = []
	for part in [[kills_format, kills], [stages_format, stages], [first_format, first], [quest_format, quest]]:
		if part[1] > 0:
			out.append(part[0] % NumberFormat.group(part[1]))
	return out


## 같은 아이템(같은 리소스, 장신구는 같은 id)을 묶어 주운 순서대로 돌려준다(순수 계산). [{item, count}]
static func item_counts(items: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in items:
		var found: bool = false
		for group in out:
			if group["item"] == item or (item is AccessoryData and group["item"] is AccessoryData and item.id == group["item"].id):
				group["count"] += 1
				found = true
				break
		if not found:
			out.append({"item": item, "count": 1})
	return out


## 아이템 이름(결과 화면도 쓴다).
static func item_text(item: Resource) -> String:
	if item is SkillData:
		return (item as SkillData).title()
	if item is AccessoryData:
		return (item as AccessoryData).label_text()
	return TranslationServer.translate("ITEM_RUNE") % (item as ElementData).name_text()


func _item_color(item: Resource) -> Color:
	if item is ElementData:
		return Color((item as ElementData).color, 1.0)
	return skill_chip_color if item is SkillData else accessory_chip_color


func _choose(choice: StringName) -> void:
	if not InputGuard.is_open_for_input(_opened_msec, Time.get_ticks_msec(), input_guard_time):
		return
	hide()
	Events.stage_clear_chosen.emit(choice)
