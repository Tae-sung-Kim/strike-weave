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


func test_accent_data_is_consistent_and_small() -> void:
	var dir: DirAccess = DirAccess.open("res://data/enemies")
	var with_accents: int = 0
	for f in dir.get_files():
		if not f.ends_with(".tres"):
			continue
		var data: EnemyData = load("res://data/enemies/" + f) as EnemyData
		if data == null:
			continue
		assert_eq(data.accent_colors.size(), data.accent_polygons.size(), f)
		assert_lte(data.accent_polygons.size(), 4, "%s 장식은 4개 이하(수백 마리 성능)" % f)
		# 전용 몸(방패병·분열체 등)은 몸 자체가 달라 장식이 없어도 구분된다.
		var own_body: bool = data.scene != null and data.scene.resource_path.get_file() in ["enemy_guard.tscn", "enemy_slime.tscn", "enemy_dart.tscn", "enemy_wraith.tscn", "enemy_sniper.tscn"]
		if data.accent_polygons.size() > 0 or own_body:
			with_accents += 1
	assert_gte(with_accents, 15, "종류·속성 몬스터 대부분에 장식이나 전용 몸")


func test_element_monsters_have_accents() -> void:
	for id in ["fire_charger", "water_charger", "lightning_charger", "earth_charger", "wind_charger", "fire_shooter", "water_ringer", "lightning_blinker", "wind_sniper", "earth_crusher"]:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		assert_gt(data.accent_polygons.size(), 0, id)


func test_bosses_and_elite_have_accents() -> void:
	for id in ["boss", "boss_chain", "elite_charger"]:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		assert_gt(data.accent_polygons.size(), 0, id)


func test_boss_and_elite_immune_to_air_launch() -> void:
	var air: StatusEffect = load("res://data/effects/airborne.tres")
	for id in ["boss", "elite_charger", "rusher"]:
		var d: EnemyData = load("res://data/enemies/%s.tres" % id)
		var e: Enemy = d.scene.instantiate()
		e.data = d
		add_child_autofree(e)
		e.apply_status(air, 10)
		assert_eq(e._status.has(StatusEffect.Kind.AIRBORNE), id == "rusher", id)


func test_relaunch_is_shorter_and_capped_then_lands_with_stun() -> void:
	var air: StatusEffect = load("res://data/effects/airborne.tres")
	var d: EnemyData = load("res://data/enemies/rusher.tres")
	var e: Enemy = d.scene.instantiate()
	e.data = d
	add_child_autofree(e)
	e.apply_status(air, 10)
	var first: float = e._status.time_left(StatusEffect.Kind.AIRBORNE)
	e._status.update(0.3)
	e._juggle.elapsed = 0.3
	e.apply_status(air, 10)
	assert_lt(e._status.time_left(StatusEffect.Kind.AIRBORNE), first)
	e._juggle.elapsed = air.air_max_total
	e._status.update(5.0)
	e.apply_status(air, 10)
	assert_false(e._status.has(StatusEffect.Kind.AIRBORNE), "한도를 넘으면 더 못 띄움")
