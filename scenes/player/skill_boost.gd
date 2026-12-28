class_name SkillBoost
extends RefCounted
# 책임: 지금 쓴 스킬의 콤보 강화 값(범위·대미지·개수·센 타격). 계산은 ComboChain이 하고, 여기는 쓸 때 정한 값을 들고 있다.
# SkillCaster가 use마다 begin()을 부르고, 맞는 순간 이 값을 읽는다. 낙하·투사체처럼 늦게 맞는 스킬은 SkillCaster가 snapshot()/restore()로 쓴 때의 값을 잠깐 끼운다.

var chain: ComboChain = ComboChain.new()
var level: int = 0
var area_mult: float = 1.0
var damage_mult: float = 1.0
var heavy: bool = false
## 같은 스킬이 더 나가는 개수(공통 규칙, 0 = 한 번).
var extra: int = 0


## 스킬 하나를 쓸 때 연속을 세고 강화 값을 정한다. 평타(태그 없음)는 연속에 영향을 주지 않고 강화도 없다.
func begin(skill: SkillData, table: ComboTable, now: float, bonus_chain_time: float) -> void:
	level = 0
	var tags: Array[StringName] = skill.combo_tags()
	if table != null and not tags.is_empty():
		level = chain.register(tags, now, table, bonus_chain_time)
	area_mult = ComboChain.scaled(skill.combo_area_scale, level, table) if level > 0 else 1.0
	# 공통 규칙: 개수는 늘고 하나당 대미지는 줄어든다(모든 스킬에 같은 함수).
	extra = ComboChain.extras(skill.combo_extra_count, level, table) if skill.multi_allowed() else 0
	damage_mult = ComboChain.damage_for(level, table) * ComboChain.scaled(skill.combo_damage_scale, level, table) if extra > 0 else 1.0
	heavy = level > 0 and skill.combo_heavy


func snapshot() -> Array:
	return [damage_mult, heavy, level]


func restore(saved: Array) -> void:
	damage_mult = saved[0]
	heavy = saved[1]
	level = saved[2]
