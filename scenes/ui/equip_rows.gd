extends RefCounted
# 책임: EquipScreen의 줄·칸을 만든다(스킬 칸, 스킬 줄, 룬 줄, "룬 빼기" 줄, 안내 글). 상태(고른 칸, 편집 중인 장착)와 설정은 EquipScreen(s)이 가진다.

## 스킬 칸에서 한 줄에 안 들어가는 이름의 글자 크기와 버튼 좌우 여백 합(px).
const LONG_NAME_FONT: int = 9
const SLOT_PADDING: float = 16.0

var s: EquipScreen


func _init(screen: EquipScreen) -> void:
	s = screen


func _find_skill(skills: Array[SkillData], id: String) -> SkillData:
	for s in skills:
		if String(s.id) == id:
			return s
	return null


func make_slot(i: int, skills: Array[SkillData]) -> Button:
	var skill: SkillData = _find_skill(skills, s.entries[i]["skill"])
	var name_text: String = tr(s.empty_text) if skill == null else skill.name_text()
	var button: Button = Button.new()
	button.custom_minimum_size = s.slot_size
	button.text = "%s  %s" % [_key_text(Player.SKILL_ACTIONS[i]), name_text]
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slot_rune: ElementData = _find_rune(s.entries[i]["rune"]) if skill != null and s.entries[i]["rune"] != "" else null
	if slot_rune != null:
		button.text = "%s  %s" % [_key_text(Player.SKILL_ACTIONS[i]), skill.with_element(slot_rune).title()]
	# 긴 이름(영어)은 잘리지 않게 작은 글자로 단어마다 줄을 바꾼다.
	var font: Font = s.get_node("Root").get_theme_font("font", "Button")
	var width: float = s.slot_size.x - SLOT_PADDING
	var long_name: bool = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s.font_size).x > width
	button.add_theme_font_size_override("font_size", LONG_NAME_FONT if long_name else s.font_size)
	if long_name:
		button.text = TextWrap.wrap_words(button.text, font, LONG_NAME_FONT, width)
	button.tooltip_text = _info_with_rune(skill, slot_rune)
	s.tip.bind(button, button.tooltip_text)
	if i == s.selected:
		_apply_style(button, _box_style(s.select_bg, s.select_border, 2))
	button.pressed.connect(s.on_slot_pressed.bind(i))
	return button


## 스킬 설명. 박힌 룬은 첫 줄(제목)에 붙여, 설명 카드가 한 줄로 잘려도 룬이 보이게 한다.
func _info_with_rune(skill: SkillData, rune: ElementData) -> String:
	var info: String = SkillInfo.text(skill, rune)
	if rune == null or info == "":
		return info
	var lines: PackedStringArray = info.split("\n")
	lines[0] += " · %s %s" % [tr("DETAIL_RUNE"), rune.name_text()]
	lines.remove_at(lines.size() - 1)  # 끝의 "박힌 룬" 줄은 제목에 옮겼으니 뺀다
	return "\n".join(lines)


func _find_rune(id: String) -> ElementData:
	for r in LoadoutSetup.all_runes(s.run):
		if String(r.id) == id:
			return r
	return null


## 스킬 줄: 이름·태그 + 버튼. 이미 장착한 스킬은 어두운 글자로 칸 번호를 붙인다.
func make_skill_row(skill: SkillData) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var button: Button = Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = s.row_height
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", s.font_size)
	var at: int = _slot_of(String(skill.id))
	var prefix: String = "[%s] " % _key_text(Player.SKILL_ACTIONS[at]) if at >= 0 else ""
	button.text = prefix + skill.list_text()
	var row_rune: ElementData = _find_rune(s.entries[at]["rune"]) if at >= 0 and s.entries[at]["rune"] != "" else null
	button.tooltip_text = _info_with_rune(skill, row_rune)
	s.tip.bind(button, button.tooltip_text)
	# 룬이 박힌 스킬은 룬을 먼저 빼야 비우거나 옮길 수 있다(룬이 같이 사라지는 사고를 막는다).
	var reason: String = s.blocked_reason(skill)
	if reason != "":
		button.disabled = true
		button.text = prefix + skill.name_text() + " · " + tr(reason)
	if at == s.selected:
		_apply_style(button, _box_style(s.select_bg, s.select_border, 2))
	elif at >= 0:
		button.modulate = s.dim_color
	button.pressed.connect(s.on_skill_pressed.bind(skill))
	row.add_child(button)
	return row


func _slot_of(skill_id: String) -> int:
	for i in s.entries.size():
		if s.entries[i]["skill"] == skill_id:
			return i
	return -1


func make_no_rune_row() -> Button:
	var button: Button = Button.new()
	# 문구로 구분: 저장돼 있던 룬은 빼면 사라지고, 이번에 새로 박은 룬은 보관함으로 돌아온다.
	var has_rune: bool = s.entries[s.selected]["rune"] != ""
	button.text = tr(s.no_rune_text) if not has_rune else tr(s.remove_return_text if LoadoutSetup.rune_is_new(s.entries, s.selected, s.added) else s.remove_lost_text)
	button.disabled = not has_rune
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = s.row_height
	button.add_theme_font_size_override("font_size", s.font_size)
	button.pressed.connect(s.on_rune_pressed.bind(""))
	return button


## 룬 줄: 이름 × 보관 개수. 누르면 칸에 박고 1개 소비한다. 칸에 이미 룬이 있거나 보관함에 없으면 꺼진다(먼저 "룬 빼기"로 부순다).
func make_rune_row(rune: ElementData, stash: Dictionary) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var swatch: ColorRect = ColorRect.new()
	swatch.custom_minimum_size = s.swatch_size
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = rune.color
	row.add_child(swatch)
	var left: int = stash.get(String(rune.id), 0)
	var button: Button = Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = s.row_height
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", s.font_size)
	button.text = tr(s.rune_format) % [rune.name_text(), left]
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.disabled = left <= 0 or s.entries[s.selected]["skill"] == "" or s.entries[s.selected]["rune"] != "" or s.selected_locked()
	var style: StyleBoxFlat = _box_style(Color(rune.color, s.chip_alpha), rune.color, 1)
	_apply_style(button, style)
	button.add_theme_stylebox_override("disabled", _box_style(Color(rune.color, s.chip_alpha * 0.5), Color(rune.color, 0.4), 1))
	button.pressed.connect(s.on_rune_pressed.bind(String(rune.id)))
	row.add_child(button)
	return row


func _key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null:
			return key_event.as_text_physical_keycode()
	return ""


## 테두리 색 칸 스타일(고른 칸·끼워진 스킬은 굵은 금색, 룬은 룬 색).
func _box_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(3)
	return style


func _apply_style(button: Button, style: StyleBoxFlat) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)


## 목록이 비었을 때 보여 주는 안내 글(번역 키).
func hint(key: String) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.68))
	return label


## "Q 다음에:  W ×1.5 · E ×2 융해": 고른 칸의 스킬 다음에 쓰면 배율이 달라지거나 반응이 터지는 칸들. 줄이 길면 다음 줄로 넘긴다.
## 판 시작 때와 같은 스킬(룬·강화 옵션 포함)로 계산한다: 옵션이 거는 상태도 반응을 만든다.
func fill_combo_line(line: HFlowContainer) -> void:
	var slots: Array[SkillData] = LoadoutSetup.resolve(s.entries, LoadoutSetup.all_skills(s.run), LoadoutSetup.all_runes(s.run), SaveManager.unlocked_skill_ids(), RunManager.weapon_type())
	for i in slots.size():
		if slots[i] != null:
			slots[i] = RunLoadout.leveled(slots[i], s.run)
	var prev: SkillData = slots[s.selected]
	if prev != null:
		for i in slots.size():
			if i == s.selected or slots[i] == null:
				continue
			var pair: Dictionary = SkillCombo.pair(prev, slots[i], RunManager.QUEST_COMBO_TABLE)
			var multiplier: float = pair["multiplier"]
			if is_equal_approx(multiplier, 1.0) and pair["reactions"].is_empty():
				continue
			var text: String = "%s ×%s" % [_key_text(Player.SKILL_ACTIONS[i]), String.num(multiplier, 2)]
			# 합성 룬은 반응이 6~7개씩 터져 줄이 넘친다: 첫 이름과 나머지 수만, 전체는 툴팁으로.
			var names: Array = pair["reactions"].map(func(r: ReactionRule) -> String: return tr(r.display_name))
			if not names.is_empty():
				text += " " + names[0]
			if names.size() > 1:
				text += " +%d" % (names.size() - 1)
			var label: Label = _combo_label(text, s.combo_bad if multiplier < 0.999 else s.combo_good)
			label.tooltip_text = ", ".join(names)
			label.mouse_filter = Control.MOUSE_FILTER_STOP
			line.add_child(label)
	if line.get_child_count() == 0:
		line.add_child(_combo_label(tr("EQUIP_COMBO_NONE"), s.dim_color))
		return
	var head: Label = _combo_label(tr("EQUIP_COMBO_AFTER") % _key_text(Player.SKILL_ACTIONS[s.selected]), s.select_border)
	line.add_child(head)
	line.move_child(head, 0)


func _combo_label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", s.font_size)
	label.add_theme_color_override("font_color", color)
	return label
