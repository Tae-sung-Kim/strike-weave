extends GutTest
# 보스 러시의 모든 웨이브가 실제 적(보스)을 내놓아야 한다(예전엔 공격 데이터를 가리켜 적이 0마리여서 웨이브가 건너뛰어졌다).


func test_every_boss_rush_wave_spawns_a_boss() -> void:
	var mode: GameMode = load("res://data/modes/boss_rush.tres")
	assert_eq(mode.waves.size(), 6)
	for i in mode.waves.size():
		var built: Array[EnemyData] = WaveSchedule.build(mode.waves[i], 0.0)
		assert_eq(built.size(), 1, "웨이브 %d" % i)
		assert_true(built[0].is_boss, "웨이브 %d 보스" % i)
