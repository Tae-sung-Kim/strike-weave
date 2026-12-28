class_name SkillSlotBar
extends HBoxContainer
# 책임: HUD 아래쪽 스킬 칸(Q~F)과 회피 칸 그리기, 칸별 쿨타임 표시. HUD가 build/start_cooldown을 부른다.
# 칸은 Godot 도형(Panel + StyleBoxFlat)으로 코드에서 만든다. 글자 크기는 테마 종류로 고른다(LabelTiny 8px는 영문·숫자만, 한글은 LabelSmall 10px부터 선명).

@export var slot_size: Vector2 = Vector2(30, 30)
@export var empty_color: Color = Color(0.3, 0.3, 0.35, 0.5)
@export var cooldown_shade: Color = Color(0, 0, 0, 0.65)
## 칸 바탕은 스킬 색을 이만큼 어둡게, 테두리는 이만큼 밝게.
@export var fill_darken: float = 0.35
@export var border_lighten: float = 0.3
@export var key_offset: Vector2 = Vector2(2, 1)
@export var outline_size: int = 2
## 남은 시간이 이보다 작으면 소수 한 자리로 보여 준다.
@export var decimal_below: float = 1.0
## 스킬 칸 오른쪽 회피 칸. 키가 마우스 버튼이라 글자를 따로 정한다.
@export var dodge_color: Color = Color(0.55, 0.55, 0.65)
@export var dodge_key_text: String = "SLOT_DODGE"
## 회피 칸 오른쪽 획득 칸(이번 판에 주운 스킬·룬 개수). 주우면 숫자가 톡 튄다.
@export var bag_color: Color = Color(0.75, 0.6, 0.35)
## 획득 칸 밑 이름(칸 안은 개수만).
@export var bag_name: String = "BAG"
@export var bag_punch_scale: float = 1.5
@export var bag_punch_time: float = 0.15
## 칸 밑 스킬 이름(마우스를 올리면 태그·정보 툴팁).
@export var name_color: Color = Color(0.9, 0.9, 0.95)
## 이름 한 줄이 들어갈 폭 = 칸 폭 + (칸 사이 간격 - 이 값). 넘으면 글자를 줄인다.
@export var name_margin: float = 2.0
@export var min_name_font: int = 6
## 이름 글자 아래 끝과 화면 아래 끝 사이 여백(px).
@export var bottom_margin: float = 4.0
@export_group("Combo Hint")
## 지금 쓰면 콤보 보너스인 칸(빛나는 테두리)과 감소인 칸(어둡게 덮음). 쿨타임 중에는 안 보인다.
@export var bonus_color: Color = Color(1.0, 0.85, 0.3)
@export var penalty_color: Color = Color(0.85, 0.2, 0.2)
@export_range(0.0, 1.0) var penalty_fill: float = 0.35
@export var hint_width: int = 2
## 빛나는 테두리가 깜빡이는 속도와 가장 흐릴 때의 불투명도.
@export var pulse_speed: float = 7.0
@export_range(0.0, 1.0) var pulse_min: float = 0.55
## 콤보로 쿨타임이 줄 때 칸이 번쩍이는 밝기와 시간.
@export var cut_flash: Color = Color(2.2, 2.0, 1.3)
@export var cut_flash_time: float = 0.25

var _shades: Array[ColorRect] = []
var _glows: Array[Panel] = []
## 칸마다 1 = 보너스, -1 = 감소, 0 = 보통(ComboHint가 알려 준다).
var _hints: PackedInt32Array = []
var _pulse: float = 0.0
var _cut_tween: Tween
var _time_labels: Array[Label] = []
var _cooldown_left: Array[float] = []
var _cooldown_total: Array[float] = []
var _shown_steps: Array[int] = []
var _bag_label: Label
var _bag_count: int = 0
var _bag_tween: Tween
## 마지막으로 쓴 입력 장치(true = 패드)에 맞춰 키 이름을 보여 준다.
var _pad: bool = false
var _last_skills: Array[SkillData] = []
## 가장 긴(줄이 많은) 이름의 높이. 막대 아래 끝이 화면 밖으로 나가지 않게 위치를 맞춘다.
var _name_height: float = 0.0
## hud.tscn에서 정한 원래 위쪽 위치(처음 한 번 기억).
var _home_top: float = INF


func _ready() -> void:
	Events.input_device_changed.connect(_on_device_changed)
	Events.combo_hints_changed.connect(set_hints)


func _on_device_changed(pad: bool) -> void:
	_pad = pad
	build(_last_skills)


func _process(delta: float) -> void:
	_show_hints(delta)
	for i in _cooldown_left.size():
		if _cooldown_left[i] <= 0.0:
			continue
		_cooldown_left[i] = maxf(0.0, _cooldown_left[i] - delta)
		var left: float = _cooldown_left[i]
		_shades[i].size.y = slot_size.y * left / _cooldown_total[i]
		# 보이는 숫자가 바뀔 때만 글자를 새로 만든다(매 프레임 문자열 할당을 피한다).
		var step: int = ceili(left * 10.0) if left < decimal_below else ceili(left) * 10
		if step != _shown_steps[i]:
			_shown_steps[i] = step
			_time_labels[i].text = "" if left <= 0.0 else ("%.1f" % (step / 10.0) if left < decimal_below else str(ceili(left)))


## 칸 수는 Player.SKILL_ACTIONS 기준 + 마지막 회피 칸. 빈 칸은 흐리게 그린다.
func build(skills: Array[SkillData]) -> void:
	_last_skills = skills
	if _home_top == INF:
		_home_top = offset_top
	# 칸을 다시 만들어도 칸별 남은 쿨타임 표시는 이어 간다.
	var old_left: Array[float] = _cooldown_left.duplicate()
	var old_total: Array[float] = _cooldown_total.duplicate()
	if _bag_tween != null and _bag_tween.is_valid():
		_bag_tween.kill()
	if _cut_tween != null and _cut_tween.is_valid():
		_cut_tween.kill()
	for child in get_children():
		child.queue_free()
	_shades.clear()
	_glows.clear()
	_name_height = 0.0
	_time_labels.clear()
	_cooldown_left.clear()
	_cooldown_total.clear()
	_shown_steps.clear()
	for i in Player.SKILL_ACTIONS.size():
		var skill: SkillData = skills[i] if i < skills.size() else null
		_build_slot(_key_text(Player.SKILL_ACTIONS[i]), skill.color() if skill != null else empty_color, skill)
		if i < old_left.size() and skill != null:
			_cooldown_left[i] = old_left[i]
			_cooldown_total[i] = old_total[i]
	var dodge: int = Player.SKILL_ACTIONS.size()
	_build_slot(_key_text(&"dodge"), dodge_color)
	_add_caption(dodge_key_text)
	if dodge < old_left.size():
		_cooldown_left[dodge] = old_left[dodge]
		_cooldown_total[dodge] = old_total[dodge]
	_build_slot("", bag_color)
	_add_caption(bag_name)
	_bag_label = _time_labels[-1]
	_bag_label.pivot_offset = slot_size / 2.0
	_bag_label.text = str(_bag_count)
	_fit_to_bottom()
	set_hints(_hints)


## 이름이 가장 긴 칸의 아래 끝이 화면 아래 여백(bottom_margin) 안에 들어오도록 막대를 위로 올린다(이름이 3줄이어도 안 잘림). 이름이 짧으면 원래 위치(hud.tscn)를 지킨다.
func _fit_to_bottom() -> void:
	var limit: float = get_viewport_rect().size.y - bottom_margin
	var needed: float = slot_size.y + 2.0 + _name_height
	var top: float = minf(_home_top, limit - needed)
	offset_bottom = top + (offset_bottom - offset_top)
	offset_top = top



## 방금 만든 칸 아래에 이름 글자를 붙인다(번역 키 그대로 두면 언어가 바뀔 때도 따라간다).
func _add_caption(text: String) -> void:
	var caption: Label = _make_label(text, &"LabelSmall")
	caption.add_theme_color_override("font_color", name_color)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.size = Vector2(slot_size.x, 0.0)
	caption.position = Vector2(0.0, slot_size.y + 1.0)
	get_child(-1).add_child(caption)

## index = 스킬 칸 번호. 회피는 Player.SKILL_ACTIONS.size().
## 모든 칸(회피 포함)의 쿨타임 표시를 지운다.
func clear_cooldowns() -> void:
	_cooldown_left.fill(0.0)
	for i in _cooldown_left.size():
		_shades[i].size.y = 0.0
		_time_labels[i].text = ""
		_shown_steps[i] = 0


func start_cooldown(index: int, cooldown: float) -> void:
	if index >= _cooldown_left.size() or cooldown <= 0.0:
		return
	_cooldown_left[index] = cooldown
	_cooldown_total[index] = cooldown


## 콤보로 스킬 쿨타임이 줄었다(방금 쓴 칸과 회피 칸은 그대로). 줄어든 칸이 잠깐 번쩍인다.
func cut_cooldowns(ratio: float, used: SkillData) -> void:
	if _cut_tween != null and _cut_tween.is_valid():
		_cut_tween.kill()
	_cut_tween = null
	for i in Player.SKILL_ACTIONS.size():
		var slot: Control = _shades[i].get_parent()
		slot.modulate = Color.WHITE
		if _cooldown_left[i] <= 0.0 or _last_skills[i] == used:
			continue
		# 0으로 만들면 _process가 글자·가림막을 지우지 않으므로 아주 조금 남긴다.
		_cooldown_left[i] = maxf(0.001, _cooldown_left[i] - _cooldown_total[i] * ratio)
		slot.modulate = cut_flash
		if _cut_tween == null:
			_cut_tween = create_tween().set_parallel(true)
		_cut_tween.tween_property(slot, "modulate", Color.WHITE, cut_flash_time)


func _build_slot(key_text: String, color: Color, skill: SkillData = null) -> void:
	var slot: Panel = Panel.new()
	slot.custom_minimum_size = slot_size
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.bg_color = color.darkened(fill_darken) if skill != null else Color(color, color.a * 0.6)
	style.set_border_width_all(1)
	style.border_width_bottom = 2
	style.border_color = color.lightened(border_lighten) if skill != null else color
	slot.add_theme_stylebox_override("panel", style)
	add_child(slot)

	var shade: ColorRect = ColorRect.new()
	shade.color = cooldown_shade
	shade.size = Vector2(slot_size.x, 0.0)
	slot.add_child(shade)

	var key: Label = _make_label(key_text, &"LabelTiny" if key_text.length() == 1 else &"LabelSmall")
	key.position = key_offset
	slot.add_child(key)

	var time: Label = _make_label("", &"LabelMedium")
	time.size = slot_size
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(time)

	if skill != null:
		# 태그 머리글자(사범 등)는 뜻을 알기 어려워 칸에서 뺐다. 태그와 정보는 일시정지 메뉴의 스킬 목록에서 본다.
		# 칸 너비를 넘으면 띄어쓰기에서 줄을 바꾼다(예: 투척 / 단검). 자동 줄바꿈은 한글 글자 사이에서도 끊는다.
		var title: Label = _make_label(skill.title(), &"LabelSmall")
		title.add_theme_color_override("font_color", name_color)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var font: Font = title.get_theme_font("font")
		var font_size: int = title.get_theme_font_size("font_size")
		# 룬(속성)이 박힌 스킬은 속성 이름을 윗줄, 스킬 이름을 아랫줄에 두어 두 줄로 정리한다(예: 불 / 폭발 화살). 그 밖에 칸보다 길면 띄어쓰기에서 줄을 바꾼다.
		if skill.element != null:
			var skill_name: String = skill.name_text()
			if font.get_string_size(skill_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > slot_size.x + maxf(get_theme_constant("separation") - name_margin, 0.0):
				skill_name = skill_name.replace(" ", "\n")
			title.text = "%s\n%s" % [skill.element.name_text(), skill_name]
		elif font.get_string_size(skill.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > slot_size.x:
			title.text = skill.title().replace(" ", "\n")
		# 옆 칸 이름과 겹치지 않게 가장 긴 줄이 칸 폭 + 간격 안에 들어올 때까지 글자를 줄인다.
		var max_w: float = slot_size.x + maxf(get_theme_constant("separation") - name_margin, 0.0)
		var fit_size: int = font_size
		while fit_size > min_name_font and _widest_line(font, title.text, fit_size) > max_w:
			fit_size -= 1
		if fit_size != font_size:
			title.add_theme_font_size_override("font_size", fit_size)
		# 넓은 상자에 가운데 정렬해 글자가 칸 가운데에 오게 한다.
		title.size = Vector2(slot_size.x * 3.0, 0.0)
		title.position = Vector2(-slot_size.x, slot_size.y + 2.0)
		slot.add_child(title)
		_name_height = maxf(_name_height, title.get_line_height() * (title.text.count("\n") + 1))

	var glow: Panel = Panel.new()
	glow.size = slot_size
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.hide()
	slot.add_child(glow)
	_glows.append(glow)
	_shades.append(shade)
	_time_labels.append(time)
	_cooldown_left.append(0.0)
	_cooldown_total.append(1.0)
	_shown_steps.append(-1)


func set_hints(hints: PackedInt32Array) -> void:
	_hints = hints
	for i in mini(hints.size(), Player.SKILL_ACTIONS.size()):
		_glows[i].add_theme_stylebox_override("panel", _hint_style(hints[i] > 0))


func _hint_style(bonus: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(4)
	style.set_border_width_all(hint_width)
	style.border_color = bonus_color if bonus else penalty_color
	style.bg_color = Color(style.border_color, 0.0) if bonus else Color(penalty_color.darkened(0.6), penalty_fill)
	style.set_expand_margin_all(float(hint_width) if bonus else 0.0)
	return style


## 쿨타임이 끝난 칸만 보인다. 보너스는 깜빡이고 감소는 가만히 있다.
func _show_hints(delta: float) -> void:
	_pulse += delta * pulse_speed
	var alpha: float = lerpf(pulse_min, 1.0, 0.5 + 0.5 * sin(_pulse))
	for i in _glows.size():
		var hint: int = _hints[i] if i < _hints.size() else 0
		_glows[i].visible = hint != 0 and _cooldown_left[i] <= 0.0
		_glows[i].modulate.a = alpha if hint > 0 else 1.0


func _make_label(text: String, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", outline_size)
	return label


## 키 글자는 Input Map에서 읽는다(키를 바꾸면 표시도 따라 바뀐다). 패드를 쓰는 중이면 패드 버튼 이름.
func _key_text(action: StringName) -> String:
	return InputHint.text(action, _pad, InputHint.joy_name())


## 가방 개수. 늘었으면 숫자를 톡 튀게 한다(칸을 다시 만들어도 개수는 이어 간다).
func set_bag_count(count: int) -> void:
	var grew: bool = count > _bag_count
	_bag_count = count
	if _bag_label == null:
		return
	_bag_label.text = str(count)
	if grew:
		if _bag_tween != null and _bag_tween.is_valid():
			_bag_tween.kill()
		_bag_label.scale = Vector2.ONE * bag_punch_scale
		_bag_tween = create_tween()
		_bag_tween.tween_property(_bag_label, "scale", Vector2.ONE, bag_punch_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _widest_line(font: Font, text: String, size: int) -> float:
	var widest: float = 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return widest
