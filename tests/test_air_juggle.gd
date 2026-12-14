extends GutTest


func test_first_launch_uses_base() -> void:
	assert_almost_eq(AirJuggle.next_duration(1.0, 0, 0.0, 0.7, 0.3, 2.0), 1.0, 0.001)


func test_relaunch_shrinks() -> void:
	assert_almost_eq(AirJuggle.next_duration(1.0, 1, 0.5, 0.7, 0.3, 2.0), 0.7, 0.001)
	assert_almost_eq(AirJuggle.next_duration(1.0, 2, 1.0, 0.7, 0.3, 2.0), 0.49, 0.001)


func test_never_below_minimum() -> void:
	assert_almost_eq(AirJuggle.next_duration(1.0, 9, 0.5, 0.7, 0.3, 2.0), 0.3, 0.001)


func test_capped_by_total_and_stops() -> void:
	assert_almost_eq(AirJuggle.next_duration(1.0, 1, 1.8, 0.7, 0.3, 2.0), 0.2, 0.001)
	assert_eq(AirJuggle.next_duration(1.0, 1, 2.0, 0.7, 0.3, 2.0), 0.0)
