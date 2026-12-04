extends GutTest
# 웨이브 데이터 규칙: 일반 6개 + 마지막 보스, 갈수록 쉬워지지 않음.

const RUN: RunData = preload("res://data/waves/run_default.tres")


func _total_hp(wave: WaveData) -> int:
	var total: int = 0
	for entry in wave.entries:
		total += entry.enemy.max_hp * entry.count
	return total


func test_six_normal_then_boss() -> void:
	assert_eq(RUN.waves.size(), 7)
	for i in RUN.waves.size():
		assert_eq(RUN.waves[i].is_boss_wave, i == RUN.waves.size() - 1, "웨이브 %d" % (i + 1))


func test_entries_valid() -> void:
	for i in RUN.waves.size():
		for entry in RUN.waves[i].entries:
			assert_not_null(entry.enemy, "웨이브 %d 적 비어 있음" % (i + 1))
			assert_gt(entry.count, 0)


func test_difficulty_never_drops() -> void:
	for i in range(1, RUN.waves.size() - 1):
		var prev: WaveData = RUN.waves[i - 1]
		var cur: WaveData = RUN.waves[i]
		assert_true(_total_hp(cur) >= _total_hp(prev), "웨이브 %d 체력 합 %d < %d" % [i + 1, _total_hp(cur), _total_hp(prev)])
		assert_true(cur.time_limit >= prev.time_limit, "웨이브 %d 시간 제한" % (i + 1))
		assert_gt(cur.time_limit, 0.0, "일반 웨이브는 시간 제한이 있음")
