class_name FocusTracker
extends RefCounted
# 책임: 집중 무기의 쌓임(마지막으로 맞힌 적, 쌓인 횟수, 시각)을 들고 타격 배율을 정한다. 계산은 FocusStack이 한다.

var _enemy: Enemy
var _spawn_id: int = 0
var _count: int = 0
var _time: float = 0.0
## 집중으로 맞힌 적이 그 타격에 죽었다: 다음 적은 새로 시작하지 않고 쌓인 집중을 이어 받는다(한 번).
var _carry: bool = false


## 이번 타격의 배율을 돌려주고 쌓인 횟수를 갱신한다(꺼진 무기는 1).
func multiplier(enemy: Enemy, skill: SkillData, weapon: WeaponData, bonus_max: float, now: float) -> float:
	if weapon.focus_per_hit <= 0.0:
		return 1.0
	var same: bool = _carry or (enemy == _enemy and enemy.spawn_id == _spawn_id)
	_carry = false
	var cap: float = weapon.focus_max + bonus_max
	var count: int = FocusStack.stacks(_count, same, now - _time, weapon.focus_reset_time)
	_enemy = enemy
	_spawn_id = enemy.spawn_id
	# 집중 폭발: 쌓인 집중을 이 타격에 몰아 쓰고 처음부터.
	var burst: float = 1.0 + count * skill.focus_burst
	var kept: int = 0 if skill.focus_burst > 0.0 else count + 1
	_count = kept
	_time = now
	Events.focus_changed.emit(kept, FocusStack.multiplier(kept, weapon.focus_per_hit, cap) - 1.0, weapon.focus_reset_time)
	return burst * FocusStack.multiplier(count, weapon.focus_per_hit, cap)


## 방금 맞힌 적이 죽었으면 다음 적이 쌓인 집중을 이어 받게 한다.
func carry_if_killed(enemy: Enemy) -> void:
	if enemy == _enemy and enemy.is_dead():
		_carry = true
