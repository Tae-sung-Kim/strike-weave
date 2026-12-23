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
