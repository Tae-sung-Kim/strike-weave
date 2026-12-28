# 책임: 지형 위에서 받는 주기 효과(불 화상, 번개 감전, 독 겹 피해)와 밟으면 걸리는 상태(콤보·반응의 첫 타). 보스와 같은 속성 적은 제외.
# Enemy가 들고 매 프레임 update를 부른다. 상태 타이머만 가지고 대미지·상태는 Enemy에 맡긴다.
extends RefCounted

const SHOCK: StatusEffect = preload("res://data/effects/shock.tres")

var e: Enemy
var _burn_left: float = 0.0
var _poison_left: float = 0.0
var _poison_stacks: int = 0
var _shock_left: float = -1.0
## 지형 상태를 다시 걸 수 있을 때까지(초). 나갔다 들어와도 이어진다.
var _status_left: float = 0.0


func _init(enemy: Enemy) -> void:
	e = enemy


func reset() -> void:
	_burn_left = 0.0
	_poison_left = 0.0
	_poison_stacks = 0
	_status_left = 0.0


## 밟으면 지형의 상태를 건다. 이미 걸려 있으면(스킬이 건 더 센 화상 등) 덮지 않고 끝나기를 기다린다.
func update_status(delta: float) -> void:
	_status_left = maxf(0.0, _status_left - delta)
	if _status_left > 0.0 or e.terrain == null or e.data.is_boss:
		return
	var zone: TerrainData = e.terrain.status_terrain_at(e.global_position, e.data.element)
	var effect: StatusEffect = zone.enemy_status as StatusEffect if zone != null else null
	if effect == null or e.has_status(effect.kind):
		return
	_status_left = zone.status_interval
	e.apply_status(effect, 0)


## 불 지형 위에서 주기마다 최대 체력 비율 화상(번쩍임만).
func update_burn(delta: float) -> void:
	var pct: float = e.terrain.burn_percent_at(e.global_position, e.data.element) if e.terrain != null and not e.data.is_boss else 0.0
	if pct <= 0.0:
		_burn_left = 0.0
		return
	if _burn_left <= 0.0:
		_burn_left = e.terrain.burn_interval_at(e.global_position)
	_burn_left -= delta
	if _burn_left <= 0.0:
		_burn_left = e.terrain.burn_interval_at(e.global_position)
		e.lose_hp(maxi(1, roundi(e.max_hp * pct)))


## 번개 지형 위에서 주기마다 감전(경직).
func update_shock(delta: float) -> void:
	var zone: TerrainData = e.terrain.shock_terrain_at(e.global_position, e.data.element) if e.terrain != null and not e.data.is_boss else null
	if zone == null:
		_shock_left = -1.0
		return
	if _shock_left < 0.0:
		_shock_left = zone.shock_interval
	_shock_left -= delta
	if _shock_left <= 0.0:
		_shock_left = zone.shock_interval
		var shock: StatusEffect = SHOCK.duplicate()
		shock.duration = zone.shock_time
		e.apply_status(shock, 0)


## 독 지형 위에서 주기마다 독이 쌓이며 겹 수 × 비율만큼 피해(벗어나면 초기화).
func update_poison(delta: float) -> void:
	var zone: TerrainData = e.terrain.poison_terrain_at(e.global_position, e.data.element) if e.terrain != null and not e.data.is_boss else null
	if zone == null:
		_poison_stacks = 0
		_poison_left = 0.0
		return
	if _poison_left <= 0.0:
		_poison_left = zone.poison_interval
	_poison_left -= delta
	if _poison_left <= 0.0:
		_poison_left = zone.poison_interval
		_poison_stacks = mini(_poison_stacks + 1, zone.poison_max_stacks)
		e.lose_hp(maxi(1, roundi(e.max_hp * zone.poison_percent * _poison_stacks)))
