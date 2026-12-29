class_name MainMenu
extends Control
# 책임: 메인 화면. 보유 재화, 시작(RunManager가 아레나로 보냄)·종료, 모드·난이도 고르기, 무기·스킬·장착·룬·설정 창 열기.
# 무기 강화는 WeaponScreen, 스킬 해금·조합은 SkillScreen이 맡는다(각자 SaveManager로 재화를 쓰고 저장).

## 글자는 번역 키(translations/strings.csv). %d = 보유 재화.
@export var currency_format: String = "MENU_CURRENCY"
## 제목이 위아래로 떠 있는 거리(px)와 한 번 오르내리는 시간.
@export var title_float: float = 3.0
@export var title_float_time: float = 1.6
## 시련(난이도) 글자(번역 키). 순서: 단계 번호(1부터), 적 강해지는 %.
@export var tier_format: String = "TIER_LABEL"
@export var tier_base_text: String = "TIER_BASE"
@export var tier_run: RunData = preload("res://data/waves/run_default.tres")

## 준비 메뉴 버튼(왼쪽 패널 아래 두 줄): 줄 폭, 버튼 사이 간격. 위쪽 버튼의 글자 좌우 여백, 최소 폭.
@export var row_width: float = 232.0
@export var row_gap: float = 8.0
## 오른쪽 위 버튼과 화면 오른쪽 끝 사이(px).
@export var top_margin: float = 6.0
## 오른쪽 위 버튼(가이드·업적·기록·설정·종료) 글자 크기: 영어에서도 제목과 겹치지 않게 조금 작게.
@export var top_font_size: int = 10
## 스킬 창 위쪽 탭(장착·강화조합·룬) 글자 크기.
@export var hub_tab_font_size: int = 12
## 단계 모드가 아닐 때 비는 "시작 단계" 줄의 높이(이만큼 카드와 아래 버튼을 끌어올린다).
@export var stage_row_height: float = 28.0
## 보스 러시에서 "시작 단계" 줄 자리에 보이는 각성 규칙 글자 크기·색.
@export var rules_font_size: int = 9
@export var rules_color: Color = Color(1.0, 0.72, 0.45)
## 뒤 보스 실루엣: 보스 색을 얼마나 어둡게(0~1), 불투명도.
@export var silhouette_darken: float = 0.72
@export var silhouette_alpha: float = 0.6

@onready var title: Label = $Title
@onready var tagline: Label = $Tagline
@onready var currency_label: Label = $Currency
@onready var start_button: Button = $Buttons/Start
@onready var weapon_button: Button = $Buttons/Weapon
@onready var skills_button: Button = $Buttons/Skills
@onready var look_button: Button = $Buttons/Look
@onready var tier_prev: Button = $Buttons/TierPrev
@onready var tier_next: Button = $Buttons/TierNext
@onready var tier_label: Label = $Buttons/TierLabel
@onready var mode_prev: Button = $Buttons/ModePrev
@onready var mode_next: Button = $Buttons/ModeNext
@onready var mode_label: Label = $Buttons/ModeLabel
@onready var stage_prev: Button = $Buttons/StagePrev
@onready var stage_next: Button = $Buttons/StageNext
@onready var stage_label: Label = $Buttons/StageLabel
@onready var stage_title: Label = $Buttons/StageTitle
@onready var stage: MenuStage = $Stage

var _mode_focus: Button
var _tier_focus: Button
var _stage_focus: Button
var _stage_ready: bool = false
var _version_label: Label
## 고른 의뢰 한 줄(보기만).
var _quest_label: Label
## 배치·꾸밈·방향키 연결.
var _decor: MenuDecor = MenuDecor.new(self)
@onready var training_button: Button = $Buttons/Training
@onready var settings_button: Button = $Buttons/Settings
@onready var records_button: Button = $Buttons/Records
@onready var guide_button: Button = $Buttons/Guide
@onready var guide_screen: GuideScreen = $GuideScreen
@onready var achievements_button: Button = $Buttons/Achievements
@onready var achievement_screen: AchievementScreen = $AchievementScreen
@onready var record_screen: RecordScreen = $RecordScreen
@onready var quit_button: Button = $Buttons/Quit
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var weapon_screen: WeaponScreen = $WeaponScreen
@onready var skill_screen: SkillScreen = $SkillScreen
@onready var equip_screen: EquipScreen = $EquipScreen
@onready var rune_screen: RuneScreen = $RuneScreen
## 스킬 버튼 하나로 여는 장착·강화조합·룬 탭 묶음.
var _skill_hub: SkillHub = SkillHub.new()
@onready var look_screen: LookScreen = $LookScreen


func _ready() -> void:
	Music.play(MusicData.Kind.MENU)
	UiSkin.frame($Buttons/Backdrop, 8, 1)
	UiSkin.frame($Buttons/Card, 5, 1)
	_decor.setup()
	_decor.layout_row.call_deferred()
	_decor.layout_top.call_deferred()
	# 게임 이름(가제)은 프로젝트 설정 한 곳에만 둔다.
	title.text = ProjectSettings.get_setting("application/config/name")
	tagline.text = "MENU_TAGLINE"
	_version_label = _corner_label(298, Color(1, 1, 1, 0.5))
	_show_version()
	_quest_label = _corner_label(283, Color(0.75, 1.0, 0.8, 0.9))
	# 모드·난이도 줄은 키보드로 잡을 투명 버튼 하나씩(좌우 키 = 값 바꾸기). 화살표 버튼은 마우스용이라 포커스를 받지 않는다.
	_mode_focus = _decor.make_row_focus(mode_label, _change_mode)
	_tier_focus = _decor.make_row_focus(tier_label, _change_tier)
	_stage_focus = _decor.make_row_focus(stage_label, _change_stage)
	stage_prev.focus_mode = Control.FOCUS_NONE
	stage_next.focus_mode = Control.FOCUS_NONE
	stage_prev.pressed.connect(_change_stage.bind(-1))
	stage_next.pressed.connect(_change_stage.bind(1))
	start_button.pressed.connect(Events.run_start_requested.emit)
	training_button.pressed.connect(Events.training_requested.emit)
	quit_button.pressed.connect(get_tree().quit)
	_link(weapon_button, weapon_screen.open, weapon_screen.closed)
	add_child(_skill_hub)
	_skill_hub.setup([equip_screen, skill_screen, rune_screen], hub_tab_font_size)
	_link(skills_button, _skill_hub.open.bind(0), _skill_hub.closed)
	_link(look_button, look_screen.open, look_screen.closed)
	_link(guide_button, guide_screen.open, guide_screen.closed)
	_link(achievements_button, achievement_screen.open, achievement_screen.closed)
	_link(records_button, record_screen.open, record_screen.closed)
	_link(settings_button, settings_menu.open, settings_menu.closed)
	tier_prev.pressed.connect(_change_tier.bind(-1))
	tier_next.pressed.connect(_change_tier.bind(1))
	mode_prev.focus_mode = Control.FOCUS_NONE
	mode_next.focus_mode = Control.FOCUS_NONE
	tier_prev.focus_mode = Control.FOCUS_NONE
	tier_next.focus_mode = Control.FOCUS_NONE
	mode_prev.pressed.connect(_change_mode.bind(-1))
	mode_next.pressed.connect(_change_mode.bind(1))
	_refresh()
	(_mode_focus if start_button.disabled else start_button).grab_focus()
	_link_focus()
	_float_title()


## 버튼으로 창을 열고, 닫히면 그 버튼으로 포커스를 돌리고 재화 글자를 다시 쓴다(언어도 바뀌었을 수 있다).
func _link(button: Button, open: Callable, closed: Signal) -> void:
	button.pressed.connect(open)
	closed.connect(button.grab_focus)
	closed.connect(_refresh)


func _refresh() -> void:
	# 창에서 사고 팔고 강화한 뒤 업적을 확인한다(달성하면 알림).
	Achievements.check(true)
	currency_label.text = tr(currency_format) % NumberFormat.group(SaveManager.get_currency())
	_quest_label.text = RunQuests.chosen_line(RunManager.RUN)
	_decor.fit_currency_chip.call_deferred()
	_refresh_tier()
	_refresh_mode()
	# 무기·외형이 바뀌었을 수 있어 무대의 캐릭터를 다시 세운다(처음 한 번은 무대가 이미 세웠다).
	if _stage_ready:
		stage.rebuild()
	_stage_ready = true


func _float_title() -> void:
	var base: float = title.position.y
	var tween: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(title, "position:y", base - title_float, title_float_time)
	tween.tween_property(title, "position:y", base, title_float_time)


func _change_tier(step: int) -> void:
	if RunManager.mode().endless:
		_change_stage(step)
		return
	SaveManager.set_selected_tier(SaveManager.get_selected_tier(RunManager.mode()) + step, RunManager.mode())
	SaveManager.save()
	_refresh_tier()
	_show_boss()


## 열린 단계 안에서만 고른다. 첫 단계는 "기본", 그 위는 "시련 N단계 (적 +n%)".
func _refresh_tier() -> void:
	var tier: int = SaveManager.get_selected_tier(RunManager.mode())
	var data: DifficultyData = tier_run.difficulties[mini(tier, tier_run.difficulties.size() - 1)]
	var bonus: int = roundi(RunManager.mode().power_bonus(tier, data) * 100.0)
	var rush: bool = RunManager.mode().stage_spec == null
	($Buttons/TierTitle as Label).text = "MENU_TIER_TITLE_RUSH" if rush else "MENU_TIER_TITLE"
	tier_label.text = tr(tier_base_text) if tier == 0 else tr(tier_format + ("_RUSH" if rush else "")) % [tier, bonus]
	tier_prev.disabled = tier <= 0
	tier_next.disabled = tier >= SaveManager.get_unlocked_tier(RunManager.mode())
	# 무한 모드는 시련이 없다: 이 줄을 시작 지점 줄로 쓴다(잠겨 있으면 여는 조건).
	if RunManager.mode().endless:
		_show_endless_row()
		return
	_decor.rules_label.text = GuideText.awaken_rules(RunManager.mode(), tier)


## 모드는 저장하지 않는다(RunManager가 이번 실행 동안만 기억). 목록 끝에서 멈춘다.
func _change_mode(step: int) -> void:
	var next: int = RunManager.selected_mode + step
	if next < 0 or next >= RunManager.MODES.size():
		return
	RunManager.selected_mode = next
	_refresh_mode()


func _refresh_mode() -> void:
	mode_label.text = tr(RunManager.mode().display_name)
	# 잠긴 모드(무한 모드)는 보여 주되 시작할 수 없다.
	start_button.disabled = _endless_locked()
	if start_button.disabled and start_button.has_focus():
		_mode_focus.grab_focus()
	mode_label.modulate.a = 0.55 if _endless_locked() else 1.0
	_refresh_tier()
	mode_prev.disabled = RunManager.selected_mode <= 0
	var next: int = RunManager.selected_mode + 1
	mode_next.disabled = next >= RunManager.MODES.size()
	_refresh_stage()


## 뒤 실루엣 = 단계 모드는 시작 단계에서 처음 만날 보스, 보스 러시는 최종 보스. 보스들이 몸을 같이 쓰므로 보스 색을 어둡게 입혀 구분한다(바뀌었을 때만 다시 세운다).
func _show_boss() -> void:
	var mode: GameMode = RunManager.mode()
	var boss: EnemyData = StageGen.next_boss(mode, SaveManager.selected_stage(RunManager.weapon_id()))
	if boss != null and mode.stage_spec == null:
		# 보스 러시: 고른 각성 단계의 최종 보스 변종(색이 속성 쪽으로 바뀐다).
		boss = ZoneBias.boss_variant(boss, AwakenBoss.zone_for(mode, SaveManager.get_selected_tier(mode), mode.waves.size() - 1, RunManager.RUN.zones))
	if boss == null or boss.scene == null:
		return
	var tint: Color = Color(boss.tint.darkened(silhouette_darken), silhouette_alpha)
	if stage.figures[0] == boss.scene and stage.tints[0].is_equal_approx(tint):
		return
	stage.figures[0] = boss.scene
	stage.tints[0] = tint
	stage.rebuild()


## 시작 단계는 단계 모드에서만 보인다. 지금 무기 기준으로 1~열린 단계 안에서 고른다.
func _change_stage(step: int) -> void:
	var id: String = RunManager.weapon_id()
	if RunManager.mode().endless:
		EndlessProgress.step(SaveManager.data["weapon_stages"], id, RunManager.mode().stage_spec.boss_every, step)
		SaveManager.save()
		_show_endless_row()
		return
	SaveManager.set_selected_stage(id, SaveManager.selected_stage(id) + step)
	SaveManager.save()
	_refresh_stage()


func _refresh_stage() -> void:
	# 무한 모드는 난이도 줄 자리에 시작 지점을 보여 주므로 단계 줄이 없다.
	var on: bool = RunManager.mode().stage_spec != null and not RunManager.mode().endless
	# 단계 줄이 없는 모드(보스 러시·무한)는 그 자리에 규칙 한 줄을 보여 카드 모양이 모드마다 같다.
	var rules: bool = not on and (RunManager.mode().tier_count > 0 or RunManager.mode().endless)
	_decor.shift_rows(0.0 if on or rules else -stage_row_height)
	_decor.rules_label.visible = rules
	for c in [stage_title, stage_prev, stage_label, stage_next, _stage_focus]:
		c.visible = on
	if _decor.stripes.size() == 3:
		_decor.stripes[2].visible = on
	if not on:
		_link_focus()
		_show_boss()
		return
	var id: String = RunManager.weapon_id()
	var pick: int = SaveManager.selected_stage(id)
	var top: int = SaveManager.unlocked_stage(id)
	stage_label.text = tr("STAGE_LABEL") % [pick, top]
	stage_prev.disabled = pick <= 1
	stage_next.disabled = pick >= top
	_link_focus()
	_show_boss()


func _corner_label(y: float, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", 9)
	label.modulate = color
	label.position = Vector2(18, y)
	add_child(label)
	return label


func _show_version() -> void:
	_version_label.text = tr("MENU_VERSION") % ProjectSettings.get_setting("application/config/version")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_decor.layout_row.call_deferred()
		_decor.layout_top.call_deferred()
		_show_version()
		_refresh_tier()


func _endless_locked() -> bool:
	var m: GameMode = RunManager.mode()
	return m.endless and not EndlessProgress.is_open(SaveManager.data["weapon_stages"], RunManager.weapon_id(), m.unlock_after_stage)


## 무한 모드: 난이도 줄 = "단계" 줄. 시작 지점(1·11·21…)만 고르고 최고 기록을 같이 보인다. 잠겨 있으면 여는 조건.
func _show_endless_row() -> void:
	var m: GameMode = RunManager.mode()
	var id: String = RunManager.weapon_id()
	var entries: Dictionary = SaveManager.data["weapon_stages"]
	($Buttons/TierTitle as Label).text = "MENU_STAGE_TITLE"
	var locked: bool = _endless_locked()
	_decor.rules_label.text = tr("MENU_ENDLESS_LOCKED") % m.unlock_after_stage if locked else tr("MENU_ENDLESS_RULES")
	var pick: int = EndlessProgress.selected(entries, id, m.stage_spec.boss_every)
	tier_label.text = tr("ENDLESS_STAGE_LABEL") % [pick, EndlessProgress.best(entries, id)]
	tier_prev.disabled = locked or pick <= 1
	tier_next.disabled = locked or pick >= EndlessProgress.starts(entries, id, m.stage_spec.boss_every)[-1]
	_link_focus()


## 방향키 이동: 줄(시작 / 모드 / 난이도 / 단계 / 준비 메뉴 / 설정·종료)마다 한 칸씩 위아래로 움직인다. 모드·난이도 줄은 좌우 키가 값을 바꾼다.
func _link_focus() -> void:
	_decor.link_rows([[start_button, training_button], [_mode_focus], [_tier_focus], [_stage_focus], [weapon_button, look_button, skills_button], [guide_button, achievements_button, records_button, settings_button, quit_button]])
