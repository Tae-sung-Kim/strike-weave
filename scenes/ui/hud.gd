extends CanvasLayer
# 책임: 전투 HUD 표시만 한다(체력 바, 스킬 칸·회피 쿨타임). 값은 Events 시그널로 받는다.
# 스킬 칸은 Godot 도형으로 코드에서 만든다. 쿨타임은 쓸 때 한 번 알림을 받고 여기서 센다.

## HIT 수 끊기는 시간(chain_time)을 가져온다.
@export var combo_table: ComboTable
@export_group("Combo Count")
## 이 수 이상일 때만 보여 준다.
@export var combo_min_shown: int = 2
@export var combo_format: String = "%d COMBO"
@export var combo_punch_scale: float = 1.4
@export var combo_punch_time: float = 0.12

@export_group("Hit Count")
## 평타 포함 모든 타격 수. 이 시간(초, 게임 시간) 안에 다음 타격이 없으면 끊긴다.
@export var hit_chain_time: float = 2.0
@export var hit_min_shown: int = 2
@export var hit_format: String = "%d HIT"

@export_group("Skill Slots")
@export var slot_size: Vector2 = Vector2(28, 28)
@export var empty_color: Color = Color(0.3, 0.3, 0.35, 0.5)
@export var cooldown_shade: Color = Color(0, 0, 0, 0.65)
@export var key_font_size: int = 8
@export var time_font_size: int = 10
@export var key_offset: Vector2 = Vector2(2, 0)
@export var outline_size: int = 2
## 남은 시간이 이보다 작으면 소수 한 자리로 보여 준다.
@export var decimal_below: float = 1.0
## 스킬 칸 오른쪽 회피 칸. 키가 마우스 버튼이라 글자를 따로 정한다.
@export var dodge_color: Color = Color(0.55, 0.55, 0.65)
@export var dodge_key_text: String = "회피"
## 칸 밑 스킬 이름, 칸 안 아래쪽 태그 첫 글자(콤보 순서를 보기 쉽게).
@export var name_font_size: int = 7
@export var name_color: Color = Color(0.9, 0.9, 0.95)
@export var tag_font_size: int = 8
@export var max_tags_shown: int = 2

var _shades: Array[ColorRect] = []
var _time_labels: Array[Label] = []
var _cooldown_left: Array[float] = []
var _cooldown_total: Array[float] = []
var _shown_steps: Array[int] = []
var _wave_text: String = ""
## 웨이브 남은 시간(초). 0 이하면 표시하지 않는다. Arena와 따로 센다(표시용).
var _wave_time_left: float = 0.0
var _wave_shown_sec: int = -1
var _combo: ComboCounter
var _combo_shown: int = 0
var _combo_tween: Tween
var _hits: ComboCounter
var _hits_shown: int = 0
var _hit_tween: Tween

@onready var health_bar: ProgressBar = $HealthBar
@onready var skill_bar: HBoxContainer = $SkillBar
@onready var wave_label: Label = $WaveLabel
@onready var xp_bar: ProgressBar = $XpBar
@onready var level_label: Label = $LevelLabel
@onready var boss_bar: ProgressBar = $BossBar
@onready var boss_label: Label = $BossBar/BossLabel
@onready var combo_label: Label = $ComboLabel
@onready var hit_label: Label = $HitLabel


func _ready() -> void:
	Events.player_health_changed.connect(_on_player_health_changed)
	Events.wave_started.connect(_on_wave_started)
	Events.xp_changed.connect(_on_xp_changed)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.skill_slots_changed.connect(_on_skill_slots_changed)
	Events.skill_used.connect(_on_skill_used)
	Events.dodge_used.connect(_on_dodge_used)
	Events.boss_health_changed.connect(_on_boss_health_changed)
	Events.combo_landed.connect(_on_combo_landed)
	_combo = ComboCounter.new(combo_table.chain_time)
	combo_label.hide()
	Events.enemy_hit_landed.connect(_on_enemy_hit_landed)
	_hits = ComboCounter.new(hit_chain_time)
	hit_label.hide()
	_on_skill_slots_changed([])


func _process(delta: float) -> void:
	_tick_wave_time(delta)
	if _combo_shown > 0 and _combo.count(RunManager.game_time()) == 0:
		_combo_shown = 0
		combo_label.hide()
	if _hits_shown > 0 and _hits.count(RunManager.game_time()) == 0:
		_hits_shown = 0
		hit_label.hide()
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


func _on_player_health_changed(current: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current


## 칸 수는 Player.SKILL_ACTIONS 기준. 빈 칸은 흐리게 그린다.
func _on_skill_slots_changed(skills: Array[SkillData]) -> void:
	# 칸을 다시 만들어도 칸별 남은 쿨타임 표시는 이어 간다(레벨업 선택 뒤).
	var old_left: Array[float] = _cooldown_left.duplicate()
	var old_total: Array[float] = _cooldown_total.duplicate()
	for child in skill_bar.get_children():
		child.queue_free()
	_shades.clear()
	_time_labels.clear()
	_cooldown_left.clear()
	_cooldown_total.clear()
	_shown_steps.clear()
	for i in Player.SKILL_ACTIONS.size():
		var skill: SkillData = skills[i] if i < skills.size() else null
		_build_slot(_key_text(Player.SKILL_ACTIONS[i]), skill.effect_color if skill != null else empty_color, skill)
		if i < old_left.size() and skill != null:
			_cooldown_left[i] = old_left[i]
			_cooldown_total[i] = old_total[i]
	# 마지막 칸 = 회피.
	var dodge: int = Player.SKILL_ACTIONS.size()
	_build_slot(dodge_key_text, dodge_color)
	if dodge < old_left.size():
		_cooldown_left[dodge] = old_left[dodge]
		_cooldown_total[dodge] = old_total[dodge]


func _on_xp_changed(level: int, xp: int, xp_to_next: int) -> void:
	xp_bar.max_value = xp_to_next
	xp_bar.value = xp
	level_label.text = "Lv %d" % level


func _on_wave_started(wave_index: int, total: int, wave: WaveData) -> void:
	_wave_text = "웨이브 %d/%d" % [wave_index + 1, total]
	_wave_time_left = wave.time_limit
	_wave_shown_sec = -1
	wave_label.text = _wave_text


## 남은 초가 바뀔 때만 글자를 새로 만든다. 마지막 웨이브는 0이 되어도 "0:00"으로 남는다.
func _tick_wave_time(delta: float) -> void:
	if _wave_time_left <= 0.0 and _wave_shown_sec <= 0:
		return
	_wave_time_left = maxf(0.0, _wave_time_left - delta)
	var sec: int = ceili(_wave_time_left)
	if sec != _wave_shown_sec:
		_wave_shown_sec = sec
		wave_label.text = "%s  %d:%02d" % [_wave_text, floori(sec / 60.0), sec % 60]


func _on_wave_cleared(wave_index: int) -> void:
	_wave_time_left = 0.0
	_wave_shown_sec = 0
	wave_label.text = "웨이브 %d 클리어!" % (wave_index + 1)


func _on_skill_used(index: int, cooldown: float) -> void:
	if index >= _cooldown_left.size() or cooldown <= 0.0:
		return
	_cooldown_left[index] = cooldown
	_cooldown_total[index] = cooldown


func _on_dodge_used(cooldown: float) -> void:
	_on_skill_used(Player.SKILL_ACTIONS.size(), cooldown)


func _build_slot(key_text: String, color: Color, skill: SkillData = null) -> void:
	var bg: ColorRect = ColorRect.new()
	bg.custom_minimum_size = slot_size
	bg.color = color
	skill_bar.add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.color = cooldown_shade
	shade.size = Vector2(slot_size.x, 0.0)
	bg.add_child(shade)

	var key: Label = _make_label(key_text, key_font_size)
	key.position = key_offset
	bg.add_child(key)

	var time: Label = _make_label("", time_font_size)
	time.size = slot_size
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bg.add_child(time)

	if skill != null:
		var tag_text: String = ""
		for tag in skill.tags.slice(0, max_tags_shown):
			tag_text += String(tag).left(1)
		var tags: Label = _make_label(tag_text, tag_font_size)
		tags.size = slot_size
		tags.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tags.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		bg.add_child(tags)
		# 칸 너비를 넘으면 띄어쓰기에서 줄을 바꾼다(예: 투척 / 단검). 띄어쓰기 없는 이름은 칸 사이 간격까지 조금 넘친다.
		var title: Label = _make_label(skill.display_name, name_font_size)
		title.add_theme_color_override("font_color", name_color)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# 자동 줄바꿈은 한글 글자 사이에서도 끊어서 직접 띄어쓰기를 줄바꿈으로 바꾼다.
		var font: Font = title.get_theme_font("font")
		if font.get_string_size(skill.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_font_size).x > slot_size.x:
			title.text = skill.display_name.replace(" ", "
")
		title.add_theme_constant_override("line_spacing", -2)
		# 넓은 상자에 가운데 정렬해 글자가 칸 가운데에 오게 한다(상자가 좁으면 오른쪽으로만 늘어난다).
		title.size = Vector2(slot_size.x * 3.0, 0.0)
		title.position = Vector2(-slot_size.x, slot_size.y - 1.0)
		bg.add_child(title)

	_shades.append(shade)
	_time_labels.append(time)
	_cooldown_left.append(0.0)
	_cooldown_total.append(1.0)
	_shown_steps.append(-1)


func _make_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", outline_size)
	return label


## 키 글자는 Input Map에서 읽는다(키를 바꾸면 표시도 따라 바뀐다).
func _key_text(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null:
			return key_event.as_text_physical_keycode()
	return "?"


## 보스 체력 바. 0이면(보스가 죽으면) 숨긴다.
func _on_boss_health_changed(hp: int, max_hp: int, boss_name: String) -> void:
	boss_bar.visible = hp > 0
	boss_bar.max_value = max_hp
	boss_bar.value = hp
	boss_label.text = boss_name


## 보너스 타격이면 HIT 수를 올리고, combo_min_shown 이상이면 보여 주며 툭 튄다. 감소 타격은 수를 끊지 않는다.
func _on_combo_landed(multiplier: float, _at: Vector2) -> void:
	if multiplier <= 1.0:
		return
	_combo_shown = _combo.hit(RunManager.game_time())
	if _combo_shown < combo_min_shown:
		return
	_combo_tween = _punch(combo_label, combo_format % _combo_shown, _combo_tween)


func _on_enemy_hit_landed() -> void:
	_hits_shown = _hits.hit(RunManager.game_time())
	if _hits_shown >= hit_min_shown:
		_hit_tween = _punch(hit_label, hit_format % _hits_shown, _hit_tween)


## 글자를 바꿔 보여 주고 툭 튀게 한다. 이전 Tween은 끊고 새 Tween을 돌려준다.
func _punch(label: Label, text: String, old: Tween) -> Tween:
	label.text = text
	label.pivot_offset = label.size / 2.0
	label.show()
	if old != null and old.is_valid():
		old.kill()
	label.scale = Vector2.ONE * combo_punch_scale
	var tween: Tween = create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, combo_punch_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween
