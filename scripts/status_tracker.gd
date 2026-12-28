class_name StatusTracker
extends RefCounted
# 순수 로직: 적 하나에 걸린 상태 효과(출혈·화상·독·빙결·감전·공중)의 남은 시간, 출혈 대미지, 감속, 상황 태그. 노드·시간 함수를 쓰지 않는다.

## kind → {effect, left, tick_left, tick_damage}
var _active: Dictionary = {}


## 효과를 건다. hit_damage = 이번에 맞힌 대미지(출혈 대미지 계산용, 0이면 상태만 걸고 대미지는 없음: 지형). 이미 걸려 있으면 시간만 처음으로.
func apply(effect: StatusEffect, hit_damage: int) -> void:
	var entry: Dictionary = _active.get(effect.kind, {})
	if entry.is_empty():
		entry["tick_left"] = effect.tick_interval
	entry["effect"] = effect
	entry["stacks"] = mini(entry.get("stacks", 0) + 1, effect.max_stacks) if effect.kind == StatusEffect.Kind.POISON else 1
	entry["left"] = effect.duration
	entry["tick_damage"] = maxi(1, roundi(hit_damage * effect.tick_ratio)) if hit_damage > 0 else 0
	_active[effect.kind] = entry


## 시간을 흘린다. 이번에 들어갈 출혈 대미지 합을 돌려준다. 시간이 다 된 효과는 지운다.
func update(delta: float) -> int:
	if _active.is_empty():
		return 0
	var total: int = 0
	for kind in _active.keys():
		var entry: Dictionary = _active[kind]
		var effect: StatusEffect = entry["effect"]
		var step: float = minf(delta, entry["left"])
		entry["left"] -= delta
		if (effect.kind == StatusEffect.Kind.BLEED or effect.kind == StatusEffect.Kind.BURN or effect.kind == StatusEffect.Kind.POISON) and effect.tick_interval > 0.0:
			entry["tick_left"] -= step
			while entry["tick_left"] <= 0.000001:
				total += entry["tick_damage"] * entry["stacks"]
				entry["tick_left"] += effect.tick_interval
		if entry["left"] <= 0.000001:
			_active.erase(kind)
	return total


## 독이 쌓인 겹 수(없으면 0).
func poison_stacks() -> int:
	return _active.get(StatusEffect.Kind.POISON, {}).get("stacks", 0)

## 이동·공격 속도 배율(빙결이면 1 - slow).
func speed_scale() -> float:
	var entry: Dictionary = _active.get(StatusEffect.Kind.CHILL, {})
	return 1.0 - (entry["effect"] as StatusEffect).slow if not entry.is_empty() else 1.0


## 감전·공중이면 true(이동·공격 갱신을 멈춘다. speed_scale을 0으로 하면 공격 타이머가 0으로 나뉘어서 따로 둔다).
func stunned() -> bool:
	return _active.has(StatusEffect.Kind.SHOCK) or _active.has(StatusEffect.Kind.AIRBORNE)


## kind 효과의 남은 시간(초). 없으면 0.
func time_left(kind: StatusEffect.Kind) -> float:
	var entry: Dictionary = _active.get(kind, {})
	return entry["left"] if not entry.is_empty() else 0.0


## tag(StatusEffect.tag)인 효과를 지운다(속성 반응이 상태를 소모할 때). 지웠으면 true.
func remove_tag(tag: StringName) -> bool:
	for kind in _active.keys():
		if (_active[kind]["effect"] as StatusEffect).tag == tag:
			_active.erase(kind)
			return true
	return false


## 걸린 효과 수(끝난 효과가 있는지 비교용).
func count() -> int:
	return _active.size()


func has(kind: StatusEffect.Kind) -> bool:
	return _active.has(kind)


## 걸린 효과의 상황 태그를 tags에 더한다.
func append_tags(tags: Array[StringName]) -> void:
	for entry in _active.values():
		var tag: StringName = (entry["effect"] as StatusEffect).tag
		if tag != &"":
			tags.append(tag)


func clear() -> void:
	_active.clear()
