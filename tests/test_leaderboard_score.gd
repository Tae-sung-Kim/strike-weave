extends GutTest

const ENDLESS: GameMode = preload("res://data/modes/endless.tres")
const RUSH: GameMode = preload("res://data/modes/boss_rush.tres")
const STAGE: GameMode = preload("res://data/modes/stage.tres")


func test_boards_per_mode_and_awaken() -> void:
	assert_eq(LeaderboardScore.board(ENDLESS, 0), "endless")
	assert_eq(LeaderboardScore.board(RUSH, 3), "boss_rush_3", "보스 러시는 각성마다")
	assert_eq(LeaderboardScore.board(STAGE, 0), "", "단계 모드는 순위 없음")


func test_score_order() -> void:
	assert_gt(LeaderboardScore.score(ENDLESS, 21, 900.0), LeaderboardScore.score(ENDLESS, 20, 100.0), "무한: 높은 단계가 위")
	assert_eq(LeaderboardScore.score(RUSH, 6, 123.4567), 123457, "보스 러시: 밀리초")


func test_implausible_runs_are_dropped() -> void:
	assert_false(LeaderboardScore.plausible(ENDLESS, 10, 10.0), "10단계를 10초에")
	assert_true(LeaderboardScore.plausible(ENDLESS, 10, 300.0))
	assert_false(LeaderboardScore.plausible(ENDLESS, 0, 300.0), "깬 단계가 없으면 안 올림")
	assert_false(LeaderboardScore.plausible(RUSH, 6, 20.0), "보스 6마리를 20초에")


func test_submit_emits_only_valid_scores() -> void:
	watch_signals(Events)
	assert_false(LeaderboardScore.submit(STAGE, "default", 0, 5, 5, 600.0))
	assert_false(LeaderboardScore.submit(RUSH, "default", 2, 6, 6, 5.0))
	assert_signal_not_emitted(Events, "leaderboard_score_ready")
	assert_true(LeaderboardScore.submit(RUSH, "default", 2, 6, 6, 200.0))
	assert_signal_emitted_with_parameters(Events, "leaderboard_score_ready", ["boss_rush_2", 200000, PackedInt32Array([200000, 0])])
