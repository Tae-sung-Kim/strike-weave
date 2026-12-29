extends CanvasLayer
# 책임: 전투 HUD 표시만 한다(체력·웨이브·보스 바, HIT/COMBO). 값은 Events 시그널로 받는다.
# 스킬 칸과 쿨타임 그리기는 SkillSlotBar(SkillBar 노드)가 한다.

## HIT 수 끊기는 시간(chain_time)을 가져온다.
@export var combo_table: ComboTable
@export_group("Combo Count")
## 이 수 이상일 때만 보여 준다.
@export var combo_min_shown: int = 2
@export var combo_format: String = "%d COMBO"
@export var combo_punch_scale: float = 1.4
@export var combo_punch_time: float = 0.12

@export_group("Combo Flash")
## 이 배율 이상인 콤보에서 화면 전체가 번쩍인다. 진하기: 배율 flash_min_multiplier → min, ×3 이상 → max.
@export var flash_min_multiplier: float = 1.5
@export_range(0.0, 1.0) var flash_alpha_min: float = 0.12
@export_range(0.0, 1.0) var flash_alpha_max: float = 0.3
@export var flash_time: float = 0.15
@export var flash_full_multiplier: float = 3.0

@export_group("Hit Count")
## 평타 포함 모든 타격 수. 이 시간(초, 게임 시간) 안에 다음 타격이 없으면 끊긴다.
@export var hit_chain_time: float = 2.0
@export var hit_min_shown: int = 2
@export var hit_format: String = "%d HIT"
## 체력 숫자. 순서: 지금, 최대.
@export var hp_format: String = "%d/%d"
## 맞으면 체력 바 뒤 흰 잔상이 이만큼 기다렸다가 이 시간 동안 따라 줄어든다.
@export var hp_trail_delay: float = 0.3
@export var hp_trail_time: float = 0.4


var _wave_text: String = ""
## 이 단계의 지금 무기 최고 기록 글자(깬 적 없으면 "--:--")를 웨이브 글자 뒤에 붙인다.
var _record_text: String = ""
var _clear_text: String = ""
## 언어가 바뀌면 웨이브 글자를 다시 만들려고 둔다(번호, 전체).
var _wave_numbers: Array[int] = [0, 0]
## 웨이브 남은 시간(초). 0 이하면 표시하지 않는다. Arena와 따로 센다(표시용).
var _wave_time_left: float = 0.0
var _wave_shown_sec: int = -1
var _combo: ComboCounter
var _combo_shown: int = 0
var _combo_tween: Tween
var _hits: ComboCounter
var _hits_shown: int = 0
var _hit_tween: Tween
var _trail_tween: Tween
var _flash_tween: Tween

@onready var health_bar: ProgressBar = $StatusPanel/HealthBar
@onready var health_trail: ProgressBar = $StatusPanel/HealthTrail
@onready var skill_bar: SkillSlotBar = $SkillBar
@onready var hp_label: Label = $StatusPanel/HpLabel
@onready var wave_label: Label = $WavePanel/WaveLabel

## 판 제한 시간 글자: 남은 초가 이 값(초) 이하면 빨간색.
@onready var boss_bar: ProgressBar = $BossBar
@onready var boss_label: Label = $BossBar/BossLabel
@onready var combo_label: Label = $ComboLabel
@onready var hit_label: Label = $HitLabel
var _pause_key: Label

@onready var combo_flash: ColorRect = $ComboFlash


func _ready() -> void:
	wave_label.minimum_size_changed.connect(_fit_wave_panel)
	var focus: FocusIndicator = FocusIndicator.new()
	focus.position = Vector2(460, 56)
	focus.size = Vector2(172, 14)
	add_child(focus)
	var chain: ChainIndicator = ChainIndicator.new()
	chain.position = Vector2(460, 72)
	chain.size = Vector2(172, 14)
	add_child(chain)
	var reward: RewardIndicator = RewardIndicator.new()
	reward.position = Vector2(8, 40)
	add_child(reward)
	var quest: QuestIndicator = QuestIndicator.new()
	quest.position = Vector2(8, 54)
	add_child(quest)
	_build_pause_hint()
	var warning: LowHealthWarning = LowHealthWarning.new()
	warning.bar = health_bar
	add_child(warning)
	move_child(warning, 0)
	Events.player_health_changed.connect(_on_player_health_changed)
	add_child(ZoneChip.new())
	Events.wave_started.connect(_on_wave_started)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.skill_slots_changed.connect(_on_skill_slots_changed)
	Events.bag_changed.connect(func(items: Array) -> void: skill_bar.set_bag_count(items.size()))
	Events.skill_used.connect(_on_skill_used)
	Events.dodge_used.connect(_on_dodge_used)
	Events.cooldowns_reset.connect(skill_bar.clear_cooldowns)
	Events.cooldowns_cut.connect(skill_bar.cut_cooldowns)
	Events.boss_health_changed.connect(_on_boss_health_changed)
	Events.combo_landed.connect(_on_combo_landed)
	_combo = ComboCounter.new(combo_table.chain_time)
	combo_label.hide()
	Events.enemy_hit_landed.connect(_on_enemy_hit_landed)
	_hits = ComboCounter.new(hit_chain_time)
	hit_label.hide()
	_on_skill_slots_changed([])
	if RunManager.training:
		wave_label.text = "TRAINING_TITLE"


## 오른쪽 아래 구석의 "[Esc] 일시정지"(키 모양 칸 + 글자, 패드면 Start). 마지막에 쓴 장치를 따라 바뀐다.
func _build_pause_hint() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -36.0
	row.offset_bottom = -6.0
	add_child(row)
	var cap: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.85)
	style.border_color = Color(1, 0.85, 0.5, 0.7)
	style.set_border_width_all(1)
	style.border_width_bottom = 2
	style.set_corner_radius_all(3)
	style.content_margin_left = 4
	style.content_margin_right = 4
	cap.add_theme_stylebox_override("panel", style)
	row.add_child(cap)
	_pause_key = Label.new()
	var key: Label = _pause_key
	key.add_theme_font_size_override("font_size", 9)
	key.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	cap.add_child(key)
	var text: Label = Label.new()
	text.text = "HUD_PAUSE_HINT"
	text.add_theme_font_size_override("font_size", 9)
	text.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	text.add_theme_color_override("font_outline_color", Color.BLACK)
	text.add_theme_constant_override("outline_size", 2)
	row.add_child(text)
	_refresh_pause_key(false)
	# 메서드로 이어야 HUD가 사라질 때 연결도 같이 끊긴다(람다는 남아서 오류).
	Events.input_device_changed.connect(_refresh_pause_key)


func _refresh_pause_key(pad: bool) -> void:
	_pause_key.text = InputHint.text(&"pause", pad, InputHint.joy_name() if pad else "").replace("Escape", "Esc")


func _process(delta: float) -> void:
	_tick_wave_time(delta)
	if _combo_shown > 0 and _combo.count(RunManager.game_time()) == 0:
		_combo_shown = 0
		combo_label.hide()
	if _hits_shown > 0 and _hits.count(RunManager.game_time()) == 0:
		_hits_shown = 0
		hit_label.hide()


func _on_player_health_changed(current: int, max_hp: int) -> void:
	health_bar.max_value = max_hp
	health_bar.value = current
	health_trail.max_value = max_hp
	if _trail_tween != null and _trail_tween.is_valid():
		_trail_tween.kill()
	if current >= health_trail.value:
		health_trail.value = current
	else:
		_trail_tween = create_tween()
		_trail_tween.tween_interval(hp_trail_delay)
		_trail_tween.tween_property(health_trail, "value", float(current), hp_trail_time)
	hp_label.text = hp_format % [current, max_hp]


func _on_skill_slots_changed(skills: Array[SkillData]) -> void:
	skill_bar.build(skills)


func _on_wave_started(wave_index: int, total: int, wave: WaveData) -> void:
	_wave_numbers = [wave_index + 1, total]
	_wave_text = _wave_title()
	_wave_time_left = RunManager.wave_time_limit(wave)
	_wave_shown_sec = -1
	_update_record(wave_index + 1)
	wave_label.text = _with_record(_wave_text)


func _wave_title() -> String:
	if RunManager.mode().stage_spec != null:
		return tr("HUD_STAGE") % _wave_numbers[0]
	return tr("HUD_BOSS") % _wave_numbers


func _with_record(text: String) -> String:
	return "%s  ·  %s" % [text, _record_text]


## 이 단계(번호 stage)의 지금 무기 기록 시간을 읽어 둔다. 한 번도 못 깼으면 "--:--".
func _update_record(stage: int) -> void:
	# 무한 모드: 단계별 시간 대신 이 무기의 최고 클리어 단계.
	if RunManager.mode().endless:
		_record_text = tr("HUD_ENDLESS_BEST") % EndlessProgress.best(SaveManager.data["weapon_stages"], RunManager.weapon_id())
		return
	var time: float = RunRecords.UNKNOWN_TIME
	for entry: Dictionary in SaveManager.records(RunRecords.weapon_key(RunManager.mode().display_name, RunManager.weapon_id())):
		if entry["progress"] == stage:
			time = entry["time"]
	_record_text = tr("HUD_STAGE_RECORD") % RunRecords.time_text(time)


## 단계를 깬 직후(RunManager가 기록을 남긴 뒤)에 새 기록 시간으로 글자를 다시 쓴다.
func _refresh_record(stage: int) -> void:
	_update_record(stage)
	wave_label.text = _with_record(_clear_text)

## 남은 초가 바뀔 때만 글자를 새로 만든다. 마지막 웨이브는 0이 되어도 "0:00"으로 남는다.
func _tick_wave_time(delta: float) -> void:
	if _wave_time_left <= 0.0 and _wave_shown_sec <= 0:
		return
	_wave_time_left = maxf(0.0, _wave_time_left - delta)
	var sec: int = ceili(_wave_time_left)
	if sec != _wave_shown_sec:
		_wave_shown_sec = sec
		wave_label.text = _with_record("%s  %d:%02d" % [_wave_text, floori(sec / 60.0), sec % 60])


func _on_wave_cleared(wave_index: int) -> void:
	_wave_time_left = 0.0
	_wave_shown_sec = 0
	_clear_text = tr("HUD_STAGE_CLEAR" if RunManager.mode().stage_spec != null else "HUD_BOSS_CLEAR") % (wave_index + 1)
	wave_label.text = _with_record(_clear_text)
	_refresh_record.call_deferred(wave_index + 1)


func _on_skill_used(index: int, cooldown: float) -> void:
	skill_bar.start_cooldown(index, cooldown)


func _on_dodge_used(cooldown: float) -> void:
	_on_skill_used(Player.SKILL_ACTIONS.size(), cooldown)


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
	_flash(multiplier)
	_combo_shown = _combo.hit(RunManager.game_time())
	if _combo_shown < combo_min_shown:
		return
	_combo_tween = _punch(combo_label, combo_format % _combo_shown, _combo_tween)


func _on_enemy_hit_landed() -> void:
	_hits_shown = _hits.hit(RunManager.game_time())
	if _hits_shown >= hit_min_shown:
		_hit_tween = _punch(hit_label, hit_format % _hits_shown, _hit_tween)


## 큰 콤보 화면 번쩍임. 눈이 피로할 수 있어 설정의 흔들림을 끄면 같이 꺼진다.
func _flash(multiplier: float) -> void:
	if multiplier < flash_min_multiplier or not SaveManager.get_setting("shake"):
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	var t: float = clampf((multiplier - flash_min_multiplier) / maxf(flash_full_multiplier - flash_min_multiplier, 0.001), 0.0, 1.0)
	combo_flash.color.a = lerpf(flash_alpha_min, flash_alpha_max, t)
	_flash_tween = create_tween()
	_flash_tween.tween_property(combo_flash, "color:a", 0.0, flash_time)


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


## 일시정지 → 설정에서 언어를 바꾸면 웨이브 글자를 새 언어로(남은 시간은 다음 틱에 다시 그린다).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _wave_numbers[0] > 0:
		_wave_text = _wave_title()
		_update_record(_wave_numbers[0])
		_wave_shown_sec = -1



## 단계 표시 상자를 글자 길이에 맞춰 가운데 기준으로 늘이고 줄인다(8px 단위로 맞춰 초 숫자가 바뀔 때 떨리지 않게).
func _fit_wave_panel() -> void:
	var panel: Control = wave_label.get_parent()
	var width: float = ceilf((wave_label.get_minimum_size().x + 24.0) / 8.0) * 8.0
	var center: float = (panel.offset_left + panel.offset_right) / 2.0
	panel.offset_left = center - width / 2.0
	panel.offset_right = center + width / 2.0
