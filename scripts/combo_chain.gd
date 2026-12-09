class_name ComboChain
extends RefCounted
# 콤보 연속(순수 로직): 스킬을 chain_time 안에 이어 쓰면 연속 수가 늘고, 늦거나 감소 콤보(배율 < 1)면 1부터 다시 센다.
# 연속 수가 ComboTable.boost_from_chain 이상이면 "콤보 강화" 단계(1~boost_max_level)가 되어 모든 스킬이 더 강하게 나간다.

var chain: int = 0
var _last_tags: Array[StringName] = []
var _last_time: float = -INF


## 스킬 하나를 쓴다(태그가 있는 스킬만 부른다). 지금 강화 단계(0 = 강화 아님)를 돌려준다.
func register(tags: Array[StringName], now: float, table: ComboTable, extra_time: float = 0.0) -> int:
	var elapsed: float = now - _last_time
	var within: bool = not _last_tags.is_empty() and elapsed <= table.chain_time + extra_time
	if within and SkillCombo.sequence_multiplier(_last_tags, tags, elapsed, table, extra_time) >= 1.0:
		chain += 1
	else:
		chain = 1
	_last_tags = tags.duplicate()
	_last_time = now
	return level_for(chain, table)


func reset() -> void:
	chain = 0
	_last_tags = []
	_last_time = -INF


static func level_for(chain_count: int, table: ComboTable) -> int:
	return clampi(chain_count - table.boost_from_chain + 1, 0, table.boost_max_level)


## 강화 단계 → 0~1 비율(최대 단계 = 1).
static func fraction(level: int, table: ComboTable) -> float:
	return float(level) / maxf(1.0, float(table.boost_max_level))


## 단계(0이면 1)에서 같은 스킬이 나가는 개수(공통 규칙, ComboTable.boost_counts).
static func count_for(level: int, table: ComboTable) -> int:
	if level <= 0:
		return 1
	if table.boost_counts.is_empty():
		return 1 + level
	return table.boost_counts[clampi(level - 1, 0, table.boost_counts.size() - 1)]


## 단계에서 하나당 대미지 비율(개수가 늘면 약해진다).
static func damage_for(level: int, table: ComboTable) -> float:
	if level <= 0 or table.boost_damage.is_empty():
		return 1.0
	return table.boost_damage[clampi(level - 1, 0, table.boost_damage.size() - 1)]


## 추가로 나가는 개수. 스킬이 override_max(최대 단계에서의 추가 개수, 0 = 공통 규칙을 따름)를 정했으면 단계 비율만큼 올림, 아니면 공통 규칙의 개수 - 1.
static func extras(override_max: int, level: int, table: ComboTable) -> int:
	if level <= 0:
		return 0
	if override_max > 0:
		return ceili(override_max * fraction(level, table))
	return count_for(level, table) - 1


## 최대 단계 배율 scale(예 1.2)을 단계 비율만큼만 적용한 배율.
static func scaled(scale: float, level: int, table: ComboTable) -> float:
	return 1.0 + (scale - 1.0) * fraction(level, table)
