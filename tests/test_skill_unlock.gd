extends GutTest
# SkillUnlock: 해금 판정·카드 후보 풀.

var base: SkillData
var locked: SkillData


func before_each() -> void:
	base = SkillData.new()
	base.id = &"slash"
	locked = SkillData.new()
	locked.id = &"dash_slash"
	locked.unlock_cost = 80


func test_is_unlocked() -> void:
	assert_true(SkillUnlock.is_unlocked(base, []), "비용 0 = 기본")
	assert_false(SkillUnlock.is_unlocked(locked, []))
	assert_true(SkillUnlock.is_unlocked(locked, ["dash_slash"]))


func test_available_filters_and_keeps_order() -> void:
	var pool: Array[SkillData] = [locked, base, null]
	assert_eq(SkillUnlock.available(pool, []), [base] as Array[SkillData])
	assert_eq(SkillUnlock.available(pool, ["dash_slash"]), [locked, base] as Array[SkillData])


func test_can_unlock() -> void:
	assert_true(SkillUnlock.can_unlock(80, locked, []))
	assert_false(SkillUnlock.can_unlock(79, locked, []))
	assert_false(SkillUnlock.can_unlock(999, locked, ["dash_slash"]), "이미 해금")
	assert_false(SkillUnlock.can_unlock(999, base, []), "기본 스킬")
