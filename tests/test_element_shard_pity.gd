extends GutTest
# 고유 속성 조각 실패 보정: 못 나오면 쌓이고, 떨어졌어도 판 정산에서 받을 때만 초기화한다(그만두면 남는다).

var _orig_path: String
var _orig_data: Dictionary
var _orig_chance: float


func before_each() -> void:
	_orig_path = SaveManager.save_path
	_orig_data = SaveManager.data
	SaveManager.save_path = "user://zz_test_shard_pity.json"
	SaveManager.data = SaveData.defaults()
	_orig_chance = RunManager.mode().element_shard_chance
	RunManager._drops.clear()


func after_each() -> void:
	RunManager.mode().element_shard_chance = _orig_chance
	RunManager._drops.clear()
	DirAccess.remove_absolute("user://zz_test_shard_pity.json")
	SaveManager.save_path = _orig_path
	SaveManager.data = _orig_data


func test_failed_roll_adds_pity() -> void:
	RunManager.mode().element_shard_chance = 0.000001
	RunLoot.element_shard(Vector2.ZERO, RunManager.mode(), RunManager.RUN, RunManager._rng)
	assert_eq(SaveManager.tx.fail_streak(RunLoot.ELEMENT_SHARD_KEY), 1)


func test_pity_resets_only_when_shard_is_granted() -> void:
	RunManager.mode().element_shard_chance = 1.0
	SaveManager.data["upgrade_fails"][RunLoot.ELEMENT_SHARD_KEY] = 3
	RunLoot.element_shard(Vector2.ZERO, RunManager.mode(), RunManager.RUN, RunManager._rng)
	assert_eq(SaveManager.tx.fail_streak(RunLoot.ELEMENT_SHARD_KEY), 3, "떨어졌을 뿐, 아직 안 받음")
	RunManager._drops.append(RunManager.RUN.element_skills[0])
	RunManager._grant_reward(false)
	assert_eq(SaveManager.tx.fail_streak(RunLoot.ELEMENT_SHARD_KEY), 0, "받으면 초기화")


## 보스 러시의 조각 확률은 보스마다가 아니라 한 판(보스 6마리) 기준이다.
func test_rush_shard_chance_is_per_run() -> void:
	var rush: GameMode = load("res://data/modes/boss_rush.tres")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var got: Array[int] = [0]
	var count: Callable = func(_item: Resource, _at: Vector2) -> void: got[0] += 1
	Events.loot_dropped.connect(count)
	for i in 3000:
		for b in rush.waves.size():
			SaveManager.data["upgrade_fails"].clear()
			RunLoot.element_shard(Vector2.ZERO, rush, RunManager.RUN, rng)
	Events.loot_dropped.disconnect(count)
	assert_almost_eq(got[0] / 3000.0, rush.element_shard_chance, 0.02)


## 단계·무한 모드의 보스 장신구는 확정이 아니라 데이터의 확률로 나온다(2026-12-28 사용자).
func test_stage_boss_accessory_is_not_guaranteed() -> void:
	var boss: EnemyData = load("res://data/enemies/boss.tres")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var got: Array[int] = [0]
	var count: Callable = func(item: Resource, _at: Vector2) -> void: got[0] += 1 if item is AccessoryData else 0
	Events.loot_dropped.connect(count)
	for path in ["stage", "endless"]:
		var mode: GameMode = load("res://data/modes/%s.tres" % path)
		got[0] = 0
		for i in 3000:
			RunLoot.roll(boss, Vector2.ZERO, mode, RunManager.tier(), 0, null, RunManager.RUN, RunManager.RUN.skill_pool, RunManager.RUN.drop_runes, rng)
		assert_almost_eq(got[0] / 3000.0, mode.boss_accessory_chance, 0.03, path)
		assert_lt(mode.boss_accessory_chance, 0.5)
	Events.loot_dropped.disconnect(count)
