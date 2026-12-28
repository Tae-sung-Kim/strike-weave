class_name RunLoot
extends RefCounted
# 책임: 판 안 드랍 판정(적 처치 → 스킬·룬·장신구, 보스 장신구·전리품·스킬 조각, 고유 속성 조각과 실패 보정). RunManager가 부른다.
# 떨어진 것은 Events.loot_dropped로 알린다. 판 상태는 갖지 않는다(인자로 받는다).

## 고유 속성 스킬 조각 실패 보정 키(세이브 upgrade_fails).
const ELEMENT_SHARD_KEY: String = "drop:element"


## 적 하나가 죽었을 때. 스킬은 조각, 룬·장신구는 보관함으로 가므로(판이 끝날 때) 이미 가진 것도 나온다.
## scale = 드랍 확률 배율(Loot.stage_scale), cap = 장신구 수치 상한(Loot.accessory_cap).
static func roll(data: EnemyData, at: Vector2, mode: GameMode, tier: DifficultyData, tier_index: int, zone: RoomZone, run: RunData, skills: Array[SkillData], rune_pool: Array[ElementData], rng: RandomNumberGenerator, scale: float = 1.0, cap: float = 1.0) -> void:
	var runes: Array[ElementData] = ZoneBias.rune_pool(rune_pool, zone.element, zone.rune_weight) if zone != null else rune_pool
	var normal: Array[AccessoryData] = Loot.accessories_of(run.accessories, false)
	var item: Resource = Loot.roll(minf(1.0, data.drop_chance * tier.drop_scale * mode.loot_scale * scale), skills, runes, run.rune_drop_ratio, rng, normal, run.accessory_drop_ratio)
	# 단계·무한 모드의 보스 장신구.
	if data.is_boss and rng.randf() < mode.boss_accessory_chance * scale:
		item = Loot.pick_accessory(normal, rng)
	# 보스 러시의 보스는 낮은 확률로 보스 전리품(한 판 확률을 보스 수로 나눠 굴린다).
	if data.is_boss and mode.boss_trophies and rng.randf() < Loot.per_try(mode.trophy_run_chance(tier_index), mode.waves.size()):
		item = Loot.pick_accessory(Loot.accessories_of(run.accessories, true), rng)
	# 보스 전리품 스킬 조각(장신구가 안 나왔을 때만 따로 굴린다).
	elif data.is_boss and mode.boss_trophies and not run.trophy_skills.is_empty() and rng.randf() < Loot.per_try(mode.shard_run_chance(tier_index), mode.waves.size()):
		item = run.trophy_skills[rng.randi_range(0, run.trophy_skills.size() - 1)]
	if item is AccessoryData and cap < 1.0:
		item = item.duplicate()
		(item as AccessoryData).roll_cap = cap
	if item != null:
		Events.loot_dropped.emit(item, at)
	if data.is_boss:
		element_shard(at, mode, run, rng, scale)


## 고유 속성 스킬 조각(보스마다. 보스 러시는 한 판 확률을 보스 수로 나눠 굴린다). 못 나오면 다음 확률이 조금 오른다(세이브에 남는 실패 보정).
static func element_shard(at: Vector2, mode: GameMode, run: RunData, rng: RandomNumberGenerator, scale: float = 1.0) -> void:
	var ids: Array = SaveManager.unlocked_skill_ids()
	var shards: Dictionary = SaveManager.data["stash"]["shards"]
	# 나올 게 없으면 굴리지 않는다(실패 보정이 헛되이 쌓이지 않게).
	if mode.element_shard_chance * scale <= 0.0 or Loot.shard_candidates(run.element_skills, ids, shards).is_empty():
		return
	var bonus: float = Pity.bonus(SaveManager.tx.fail_streak(ELEMENT_SHARD_KEY), mode.element_shard_pity_step, mode.element_shard_pity_cap)
	var chance: float = Pity.apply(mode.element_shard_chance, bonus) * scale
	if mode.boss_trophies:
		chance = Loot.per_try(chance, mode.waves.size())
	var shard: SkillData = Loot.element_shard(run.element_skills, ids, shards, chance, rng)
	# 실패 보정은 받을 때(판 정산) 초기화한다. 떨어진 조각을 못 받고 그만두면 보정이 남는다.
	if shard == null:
		# 드랍이 줄어든 약한 단계에서는 보정을 쌓지 않는다(쌓아 두고 높은 단계에서 쓰지 못하게).
		if scale >= 1.0:
			SaveManager.tx.record_attempt(ELEMENT_SHARD_KEY, false)
		return
	Events.loot_dropped.emit(shard, at + Vector2(14, 0))


## 판 정산 때: 받는 드랍에 고유 속성 조각이 있으면 실패 보정을 초기화한다.
static func settle_shard_pity(drops: Array[Resource], run: RunData) -> void:
	for item in drops:
		if item is SkillData and run.element_skills.has(item):
			SaveManager.tx.record_attempt(ELEMENT_SHARD_KEY, true)
			return
