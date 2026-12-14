extends GutTest
# StatusTracker: 출혈 틱·감속·다시 걸기·태그.

var bleed: StatusEffect
var chill: StatusEffect
var t: StatusTracker


func before_each() -> void:
	bleed = StatusEffect.new()
	bleed.kind = StatusEffect.Kind.BLEED
	bleed.duration = 3.0
	bleed.tick_interval = 0.5
	bleed.tick_ratio = 0.2
	bleed.tag = &"bleed"
	chill = StatusEffect.new()
	chill.kind = StatusEffect.Kind.CHILL
	chill.duration = 2.0
	chill.slow = 0.4
	chill.tag = &"frozen"
	t = StatusTracker.new()


func _run(seconds: float, step: float = 0.1) -> int:
	var total: int = 0
	for i in roundi(seconds / step):
		total += t.update(step)
	return total


func test_bleed_six_ticks() -> void:
	t.apply(bleed, 12)
	assert_eq(_run(3.0), 6 * 2, "3초 / 0.5초 = 6틱, 12 × 0.2 = 2(반올림)")
	assert_false(t.has(StatusEffect.Kind.BLEED), "끝나면 지움")


func test_bleed_min_one_and_big_delta() -> void:
	t.apply(bleed, 1)
	assert_eq(t.update(1.0), 2, "한 번에 1초 = 2틱, 최소 1")


func test_reapply_refreshes_time() -> void:
	t.apply(bleed, 10)
	_run(2.0)
	t.apply(bleed, 10)
	assert_eq(_run(3.0), 6 * 2)


func test_chill_speed_and_tags() -> void:
	t.apply(chill, 10)
	t.apply(bleed, 10)
	assert_almost_eq(t.speed_scale(), 0.6, 0.0001)
	var tags: Array[StringName] = []
	t.append_tags(tags)
	# StringName 정렬은 글자 순이 아니라 순서 없이 비교한다.
	assert_eq(tags.size(), 2)
	assert_has(tags, &"frozen")
	assert_has(tags, &"bleed")
	_run(2.1)
	assert_eq(t.speed_scale(), 1.0, "빙결 끝")


func test_clear() -> void:
	t.apply(chill, 10)
	t.clear()
	assert_eq(t.speed_scale(), 1.0)


func test_burn_ticks_alongside_bleed() -> void:
	var burn: StatusEffect = StatusEffect.new()
	burn.kind = StatusEffect.Kind.BURN
	burn.duration = 1.0
	burn.tick_interval = 0.5
	burn.tick_ratio = 0.5
	t.apply(burn, 10)
	t.apply(bleed, 10)
	assert_eq(_run(1.0), 2 * 5 + 2 * 2, "화상 1초 2틱 × 5 + 출혈 2틱 × 2, 따로 센다")
	assert_false(t.has(StatusEffect.Kind.BURN), "화상 1초 뒤 지움")
	assert_true(t.has(StatusEffect.Kind.BLEED), "출혈은 남음")
	assert_eq(t.speed_scale(), 1.0, "화상은 감속 없음")


func test_shock_stuns_without_damage_or_slow() -> void:
	var shock: StatusEffect = StatusEffect.new()
	shock.kind = StatusEffect.Kind.SHOCK
	shock.duration = 0.6
	t.apply(shock, 10)
	assert_true(t.stunned(), "감전 중 경직")
	assert_eq(t.speed_scale(), 1.0, "감전은 감속 값을 안 바꿈(경직은 stunned로)")
	assert_eq(_run(0.6), 0, "감전은 틱 대미지 없음")
	assert_false(t.stunned(), "끝나면 풀림")


func test_airborne_stuns_and_reports_time_left() -> void:
	var air: StatusEffect = StatusEffect.new()
	air.kind = StatusEffect.Kind.AIRBORNE
	air.duration = 1.0
	t.apply(air, 10)
	assert_true(t.stunned(), "공중 = 경직")
	assert_eq(_run(0.4), 0, "공중은 틱 대미지 없음")
	assert_almost_eq(t.time_left(StatusEffect.Kind.AIRBORNE), 0.6, 0.001, "남은 시간")
	assert_eq(t.time_left(StatusEffect.Kind.BURN), 0.0, "없는 효과는 0")
	_run(0.6)
	assert_false(t.stunned(), "끝나면 풀림")


func test_remove_tag() -> void:
	var burn: StatusEffect = StatusEffect.new()
	burn.kind = StatusEffect.Kind.BURN
	burn.duration = 3.0
	burn.tag = &"burn"
	t.apply(burn, 10)
	assert_false(t.remove_tag(&"frozen"), "없는 태그")
	assert_true(t.remove_tag(&"burn"))
	assert_false(t.has(StatusEffect.Kind.BURN))


func test_poison_stacks_and_ticks_per_stack() -> void:
	var poison: StatusEffect = load("res://data/effects/poison.tres")
	var t: StatusTracker = StatusTracker.new()
	t.apply(poison, 100)
	assert_eq(t.poison_stacks(), 1)
	var one: int = t.update(poison.tick_interval)
	t.apply(poison, 100)
	t.apply(poison, 100)
	assert_eq(t.poison_stacks(), 3)
	assert_eq(t.update(poison.tick_interval), one * 3, "겹 수만큼 대미지")
	for i in 10:
		t.apply(poison, 100)
	assert_eq(t.poison_stacks(), poison.max_stacks, "최대 겹")
	assert_eq(t.time_left(StatusEffect.Kind.POISON), poison.duration, "다시 걸리면 시간 갱신")
