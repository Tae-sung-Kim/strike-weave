extends GutTest
# BossPhase: 체력 구간 → 단계·속도 배율.

const TH: PackedFloat32Array = [0.5, 0.25]


func test_phase_boundaries() -> void:
	assert_eq(BossPhase.phase(1.0, TH), 0)
	assert_eq(BossPhase.phase(0.51, TH), 0)
	assert_eq(BossPhase.phase(0.5, TH), 1)
	assert_eq(BossPhase.phase(0.26, TH), 1)
	assert_eq(BossPhase.phase(0.25, TH), 2)
	assert_eq(BossPhase.phase(0.0, TH), 2)


func test_no_thresholds() -> void:
	assert_eq(BossPhase.phase(0.1, PackedFloat32Array()), 0)


func test_speed_scale() -> void:
	assert_eq(BossPhase.speed_scale(0, 0.25), 1.0)
	assert_almost_eq(BossPhase.speed_scale(2, 0.25), 1.5625, 0.0001)
