extends GutTest


func test_stage_mode_shows_next_boss_stage() -> void:
	var mode: GameMode = load("res://data/modes/stage.tres")
	var spec: StageSpec = mode.stage_spec
	var first: EnemyData = StageGen.next_boss(mode, 1)
	assert_not_null(first)
	assert_true(first.is_boss)
	assert_eq(StageGen.next_boss(mode, spec.boss_every), first, "보스 단계에서 시작하면 그 보스")
	assert_eq(StageGen.next_boss(mode, spec.boss_every + 1), StageGen.boss_of(StageGen.make(spec.boss_every * 2, spec)), "그 다음은 다음 보스 단계")


func test_rush_shows_last_boss() -> void:
	var rush: GameMode = load("res://data/modes/boss_rush.tres")
	assert_eq(StageGen.next_boss(rush, 1), StageGen.boss_of(rush.waves[rush.waves.size() - 1]), "보스 러시 = 최종 보스")
