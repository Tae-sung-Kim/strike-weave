extends GutTest


func test_burst_added_on_enemy_died_and_expires() -> void:
	var bursts: KillBursts = KillBursts.new()
	add_child_autofree(bursts)
	var data: EnemyData = load("res://data/enemies/charger.tres")
	Events.enemy_died.emit(data, Vector2(100, 100))
	assert_eq(bursts._bursts.size(), 1)
	bursts._process(bursts.life_time + 0.01)
	assert_eq(bursts._bursts.size(), 0, "수명이 지나면 사라진다")


func test_camera_punch_off_by_default() -> void:
	var c: FeelConfig = load("res://data/feel/default_feel.tres")
	assert_eq(c.punch_zoom, 0.0, "멀미 방지: 카메라 확대는 기본 꺼짐")
