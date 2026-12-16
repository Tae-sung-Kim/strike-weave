class_name EnemyJuggle
extends RefCounted
# 책임: 공중에 띄운 적의 저글링 기록(다시 띄운 횟수, 체공 시간, 착지 경직). 공중 효과를 저글링 규칙에 맞춘 복사본으로 돌려준다.

var relaunches: int = 0
var elapsed: float = 0.0
var land_stun: float = 0.0


func reset() -> void:
	relaunches = 0
	elapsed = 0.0
	land_stun = 0.0


## 공중 효과를 저글링 규칙에 맞춘 복사본으로. already_airborne = 이미 떠 있는가. 총 체공 한도를 넘으면 null(더 못 띄움).
func effect(effect_in: StatusEffect, already_airborne: bool) -> StatusEffect:
	var d: float = AirJuggle.next_duration(effect_in.duration, relaunches + 1 if already_airborne else 0, elapsed, effect_in.air_decay, effect_in.air_min_duration, effect_in.air_max_total)
	if d <= 0.0:
		return null
	if already_airborne:
		relaunches += 1
	land_stun = effect_in.land_stun
	var copy: StatusEffect = effect_in.duplicate()
	copy.duration = d
	return copy


## 착지: 저글링 기록을 지운다(착지 경직 값은 남겨 둔다).
func land() -> void:
	relaunches = 0
	elapsed = 0.0
