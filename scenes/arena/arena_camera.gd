class_name ArenaCamera
extends Camera2D
# 책임: 손맛 연출. 모든 타격(작게)·콤보 보너스·플레이어 피격 때 화면 흔들림(offset)과 히트스톱(Engine.time_scale을 잠깐 낮춤).
# 시간은 실제 시간으로 잰다(히트스톱 중에도 정확히 끝나게). 멈춤 중에도 끝나도록 PROCESS_MODE_ALWAYS.

@export_group("Shake")
## 콤보 흔들림 세기 = (배율 - 1) × 이 값(px), max_shake로 자른다.
@export var combo_shake_per_multiplier: float = 2.0
@export var combo_shake_time: float = 0.15
@export var max_shake: float = 4.0

@export_group("Hitstop")
## 히트스톱 중 게임 속도.
@export_range(0.0, 1.0) var hitstop_scale: float = 0.05
## 콤보 히트스톱: 배율 ×1 → 최소, ×3 이상 → 최대(초).
@export var combo_hitstop_min: float = 0.04
@export var combo_hitstop_max: float = 0.08
@export var combo_hitstop_full_multiplier: float = 3.0
@export var hurt_hitstop: float = 0.06

var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _shake_end: float = 0.0
var _stop_end: float = 0.0
var _slow_end: float = 0.0
var _punch_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.combo_landed.connect(_on_combo_landed)
	Events.player_hurt.connect(_on_player_hurt)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.combo_boosted.connect(_on_combo_boosted)
	Events.hit_landed.connect(_on_hit_landed)
	Events.perfect_dodge.connect(_on_perfect_dodge)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	var now: float = _now()
	_update_time_scale(now)
	if now < _shake_end and not get_tree().paused:
		var s: float = _shake_strength * (_shake_end - now) / _shake_time
		offset = Vector2(randf_range(-s, s), randf_range(-s, s)).round()
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO


## 시간 배율은 여기서만 정한다: 히트스톱 > 처치 슬로모 > 보통. 둘이 겹쳐도 서로 덮어쓰지 않는다.
func _update_time_scale(now: float) -> void:
	if _stop_end > 0.0 and now >= _stop_end:
		_stop_end = 0.0
	if _slow_end > 0.0 and now >= _slow_end:
		_slow_end = 0.0
	if _stop_end > 0.0:
		Engine.time_scale = hitstop_scale
	elif _slow_end > 0.0:
		Engine.time_scale = Feel.config.slowmo_scale
	else:
		Engine.time_scale = 1.0

func shake(strength: float, time: float) -> void:
	if not SaveManager.get_setting("shake"):
		return
	var now: float = _now()
	strength = minf(strength, max_shake)
	# 더 센 흔들림이 진행 중이면 약한 것으로 덮지 않는다.
	if now < _shake_end and _shake_strength * (_shake_end - now) / _shake_time > strength:
		return
	_shake_strength = strength
	_shake_time = maxf(time, 0.001)
	_shake_end = now + time


## 히트스톱. 진행 중이면 더 긴 쪽으로만 늘린다(한 프레임에 여러 적이 맞아도 한 번).
func hitstop(time: float) -> void:
	if not SaveManager.get_setting("hitstop"):
		return
	_stop_end = maxf(_stop_end, _now() + time)
	_update_time_scale(_now())


func _on_combo_landed(multiplier: float, _at: Vector2) -> void:
	if multiplier <= 1.0:
		return
	var t: float = clampf((multiplier - 1.0) / (combo_hitstop_full_multiplier - 1.0), 0.0, 1.0)
	shake((multiplier - 1.0) * combo_shake_per_multiplier, combo_shake_time)
	hitstop(lerpf(combo_hitstop_min, combo_hitstop_max, t))


## 타격 강도별 히트스톱·흔들림(FeelConfig), 처치(FINISHER)는 카메라 펀치도.
func _on_hit_landed(strength: int, _killed: bool) -> void:
	# 처치 연출 설정이 꺼져 있으면 처치 타격도 센 타격과 같은 짧은 멈춤만 쓴다.
	var stop_strength: int = strength if SaveManager.get_setting("kill_fx") else mini(strength, SkillData.HitStrength.HEAVY)
	hitstop(Feel.config.hitstop_for(stop_strength))
	shake(Feel.config.shake_for(strength), Feel.config.shake_hit_time)
	if strength >= SkillData.HitStrength.FINISHER:
		_punch()


## 웨이브의 마지막 적·보스를 잡았다: 잠깐 느려진다(히트스톱과 같은 시간 배율 관리를 쓴다).
func _on_wave_cleared(_wave_index: int) -> void:
	if not SaveManager.get_setting("kill_fx"):
		return
	_slow_end = maxf(_slow_end, _now() + Feel.config.slowmo_duration)


## 완벽 회피: 잠깐 느려지고 살짝 확대(설정 "완벽 회피 연출"로 끈다. 꺼도 "완벽 회피!" 글자는 나온다).
func _on_perfect_dodge(_at: Vector2) -> void:
	if Feel.config.perfect_dodge_slowmo <= 0.0 or not SaveManager.get_setting("dodge_fx"):
		return
	_slow_end = maxf(_slow_end, _now() + Feel.config.perfect_dodge_slowmo)
	_punch()


## 콤보 강화(연속 3회+): 단계가 높을수록 화면이 더 흔들리고, 최대 단계에서는 카메라 펀치도.
func _on_combo_boosted(_chain: int, level: int) -> void:
	shake(Feel.config.shake_heavy * level, Feel.config.shake_hit_time)
	if level >= 2:
		_punch()


func _punch() -> void:
	var c: FeelConfig = Feel.config
	# 화면 확대도 흔들림 설정을 따른다(끄면 화면이 움직이지 않게).
	if c.punch_zoom <= 0.0 or not SaveManager.get_setting("shake"):
		return
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	zoom = Vector2.ONE * (1.0 + c.punch_zoom)
	_punch_tween = create_tween().set_ignore_time_scale(true)
	_punch_tween.tween_property(self, "zoom", Vector2.ONE, c.punch_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_player_hurt(_amount: int) -> void:
	shake(Feel.config.shake_strength, Feel.config.shake_duration)
	hitstop(hurt_hitstop)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
