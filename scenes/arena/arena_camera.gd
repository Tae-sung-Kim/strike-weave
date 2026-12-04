class_name ArenaCamera
extends Camera2D
# 책임: 손맛 연출. 모든 타격(작게)·콤보 보너스·플레이어 피격 때 화면 흔들림(offset)과 히트스톱(Engine.time_scale을 잠깐 낮춤).
# 시간은 실제 시간으로 잰다(히트스톱 중에도 정확히 끝나게). 멈춤 중에도 끝나도록 PROCESS_MODE_ALWAYS.

@export_group("Shake")
## 콤보 흔들림 세기 = (배율 - 1) × 이 값(px), max_shake로 자른다.
@export var combo_shake_per_multiplier: float = 2.0
@export var combo_shake_time: float = 0.15
@export var hurt_shake: float = 3.0
@export var hurt_shake_time: float = 0.2
@export var max_shake: float = 4.0
## 모든 타격의 작은 흔들림(콤보 보너스는 아래 콤보 값이 더 세서 덮는다).
@export var basic_hit_shake: float = 0.6
@export var skill_hit_shake: float = 1.2
@export var hit_shake_time: float = 0.08

@export_group("Hitstop")
## 히트스톱 중 게임 속도.
@export_range(0.0, 1.0) var hitstop_scale: float = 0.05
## 콤보 히트스톱: 배율 ×1 → 최소, ×3 이상 → 최대(초).
@export var combo_hitstop_min: float = 0.04
@export var combo_hitstop_max: float = 0.08
@export var combo_hitstop_full_multiplier: float = 3.0
@export var hurt_hitstop: float = 0.06
## 모든 타격의 짧은 히트스톱(초). 평타는 아주 짧게, 스킬은 조금 길게.
@export var basic_hit_hitstop: float = 0.012
@export var skill_hit_hitstop: float = 0.03

var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _shake_end: float = 0.0
var _stop_end: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.combo_landed.connect(_on_combo_landed)
	Events.player_hurt.connect(_on_player_hurt)
	Events.damage_dealt.connect(_on_damage_dealt)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	var now: float = _now()
	if _stop_end > 0.0 and now >= _stop_end:
		_stop_end = 0.0
		Engine.time_scale = 1.0
	if now < _shake_end and not get_tree().paused:
		var s: float = _shake_strength * (_shake_end - now) / _shake_time
		offset = Vector2(randf_range(-s, s), randf_range(-s, s))
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO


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
	Engine.time_scale = hitstop_scale


func _on_combo_landed(multiplier: float, _at: Vector2) -> void:
	if multiplier <= 1.0:
		return
	var t: float = clampf((multiplier - 1.0) / (combo_hitstop_full_multiplier - 1.0), 0.0, 1.0)
	shake((multiplier - 1.0) * combo_shake_per_multiplier, combo_shake_time)
	hitstop(lerpf(combo_hitstop_min, combo_hitstop_max, t))


func _on_damage_dealt(_amount: int, _at: Vector2, _multiplier: float, is_skill: bool) -> void:
	shake(skill_hit_shake if is_skill else basic_hit_shake, hit_shake_time)
	hitstop(skill_hit_hitstop if is_skill else basic_hit_hitstop)


func _on_player_hurt(_amount: int) -> void:
	shake(hurt_shake, hurt_shake_time)
	hitstop(hurt_hitstop)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
