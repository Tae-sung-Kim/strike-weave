extends GutTest
# 속성별 새 몬스터가 로드되고 속성·공격 종류가 맞는지, 웨이브에 들어갔는지 확인한다.

const CASES: Array = [
	["res://data/enemies/fire_shooter.tres", &"fire", EnemyAttack.Kind.SHOOT],
	["res://data/enemies/lightning_blinker.tres", &"lightning", EnemyAttack.Kind.BLINK],
	["res://data/enemies/earth_crusher.tres", &"earth", EnemyAttack.Kind.SLAM],
	["res://data/enemies/water_ringer.tres", &"water", EnemyAttack.Kind.RING],
	["res://data/enemies/wind_sniper.tres", &"wind", EnemyAttack.Kind.SHOOT],
]


func test_element_monsters_load() -> void:
	for c in CASES:
		var data: EnemyData = load(c[0])
		assert_not_null(data, c[0])
		assert_eq(data.element, c[1])
		assert_eq(data.attack.kind, c[2])


func test_waves_use_new_monsters() -> void:
	for path in ["res://data/waves/wave_04.tres", "res://data/waves/wave_05.tres"]:
		var wave: WaveData = load(path)
		var ids: Array = []
		for e in wave.entries:
			ids.append(e.enemy.id)
		for id in [&"fire_shooter", &"lightning_blinker", &"earth_crusher", &"water_ringer", &"wind_sniper"]:
			assert_true(ids.has(id), "%s %s" % [path, id])
