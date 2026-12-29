extends Node
# 책임: 업적 기록과 달성 판정, 달성 알림. 판 중 기록(최고 배율·본 반응·연속 강화)은 Events로 받고, 판 끝 기록은 RunManager가 record_run으로 넘긴다.
# 세이브의 achievements = {"done": [id], "stats": {기록: 값}, "reactions": [반응 키], "paid": [재화 보상을 받은 id]}. 파일 저장은 SaveManager.save()로만 한다.
# 판 중에 달성하면 알림만 띄우고, 저장은 판이 끝날 때(record_run) 한다.

signal achieved(def: AchievementData)

const LIST: AchievementList = preload("res://data/achievements/achievements.tres")
## var(상수 아님): 에디터가 상수를 미리 계산하다 로드 중인 리소스를 null로 보고 파싱 오류를 내는 것을 피한다.
var run: RunData = preload("res://data/waves/run_default.tres")
const COMBO_TABLE: ComboTable = preload("res://data/skills/combo_table.tres")

var _toast: AchievementToast
## 판·웨이브 중 상태: 이번 판 반응 수, 이번 웨이브에 맞았나, 스킬을 썼나, 지금 체력 비율.
var _run_reactions: int = 0
var _hurt_in_wave: bool = false
var _skill_in_wave: bool = false
var _hp_ratio: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_toast = AchievementToast.new()
	add_child(_toast)
	achieved.connect(_toast.show_achievement)
	Events.save_failed.connect(_toast.show_save_failed)
	Events.combo_landed.connect(_on_combo_landed)
	Events.reaction_seen.connect(_on_reaction_seen)
	Events.combo_boosted.connect(_on_combo_boosted)
	Events.enemy_died.connect(_on_enemy_died)
	Events.arena_ready.connect(_on_arena_ready)
	Events.wave_started.connect(_on_wave_started)
	Events.wave_cleared.connect(_on_wave_cleared)
	Events.player_hurt.connect(func(_amount: int) -> void: _hurt_in_wave = true)
	Events.player_health_changed.connect(func(current: int, max_hp: int) -> void: _hp_ratio = float(current) / maxf(1.0, max_hp))
	Events.skill_used.connect(func(_index: int, _cd: float) -> void: _skill_in_wave = true)
	Events.perfect_dodge.connect(_on_perfect_dodge)
	Events.loot_picked.connect(_on_loot_picked)


## 총 플레이 시간(메뉴 포함, 창이 켜져 있는 동안). 저장은 다른 저장 때 함께 된다.
func _process(delta: float) -> void:
	var s: Dictionary = _store()["stats"]
	s[AchievementRules.PLAY_TIME] = float(s.get(AchievementRules.PLAY_TIME, 0.0)) + delta


func _store() -> Dictionary:
	return SaveManager.data["achievements"]


func is_done(id: StringName) -> bool:
	return _store()["done"].has(String(id))


## 업적 보상 외형을 고를 수 있나(업적이 없는 외형은 늘 된다).
## 고를 수 있는 외형: 업적 보상이면 달성, 판매 외형이면 산 것, 아니면 처음부터.
func look_unlocked(look: LookData) -> bool:
	if look.achievement != &"":
		return is_done(look.achievement)
	return not LookSelect.for_sale(look) or SaveManager.owned_look_ids().has(String(look.id))


## 지금 기록: 저장한 기록 + 세이브에서 바로 셀 수 있는 것(최고 단계, 전리품, 무기).
func stats() -> Dictionary:
	var out: Dictionary = _store()["stats"].duplicate()
	out[AchievementRules.REACTIONS] = _store()["reactions"].size()
	out[AchievementRules.BEST_STAGE] = SaveManager.best_stage_cleared()
	var endless: int = 0
	for id in SaveManager.data["weapon_stages"]:
		endless = maxi(endless, EndlessProgress.best(SaveManager.data["weapon_stages"], id))
	out[AchievementRules.ENDLESS_BEST] = endless
	var trophy_ids: Dictionary = {}
	for it in SaveManager.get_accessory_items():
		var def: AccessoryData = AccessoryBonus.find(run.accessories, it["id"])
		if def != null and def.boss_trophy:
			trophy_ids[def.id] = true
	out[AchievementRules.TROPHY_ACCS] = trophy_ids.size()
	var skills: int = 0
	for s in run.trophy_skills:
		if SaveManager.unlocked_skill_ids().has(String(s.id)):
			skills += 1
	out[AchievementRules.TROPHY_SKILLS] = skills
	out[AchievementRules.WEAPONS] = SaveManager.unlocked_weapon_ids().size() + 1
	var maxed: int = 0
	var top_level: int = 0
	for w in run.weapons:
		var done: int = 1 if SaveManager.get_weapon_level(w) >= w.max_level else 0
		out[AchievementRules.weapon_max_key(w.id)] = done
		maxed += done
		top_level = maxi(top_level, SaveManager.get_weapon_level(w))
	out[AchievementRules.WEAPON_LEVEL] = top_level
	out[AchievementRules.WEAPON_MAX] = mini(maxed, 1)
	out[AchievementRules.WEAPONS_MAXED] = maxed
	var best_skill: int = 0
	for lv in SaveManager.data["skill_levels"].values():
		best_skill = maxi(best_skill, int(lv))
	out[AchievementRules.SKILL_MAX] = 1 if best_skill >= run.skill_max_level else 0
	out[AchievementRules.SKILL_OPTION] = 1 if not run.option_unlock_levels.is_empty() and best_skill >= run.option_unlock_levels[0] else 0
	var two: int = 0
	for it in SaveManager.get_accessory_items():
		if it["opts"].size() >= 2:
			two = 1
	out[AchievementRules.TWO_OPTIONS] = two
	out[AchievementRules.STORAGE] = SaveManager.get_accessory_items().size()
	return out


## "전부" 목표(데이터 개수).
func totals() -> Dictionary:
	var trophies: int = 0
	for a in run.accessories:
		if a.boss_trophy:
			trophies += 1
	return {AchievementRules.STORAGE: AccessoryBonus.RULES.max_items, AchievementRules.REACTIONS: COMBO_TABLE.reactions.size(), AchievementRules.WEAPONS: run.weapons.size(), AchievementRules.WEAPONS_MAXED: run.weapons.size(), AchievementRules.TROPHY_ACCS: trophies, AchievementRules.TROPHY_SKILLS: run.trophy_skills.size()}


## 새로 달성한 업적을 기록하고 알린다. save = true면 파일에도 저장한다. 새로 달성한 목록을 돌려준다.
func check(save: bool = false) -> Array[AchievementData]:
	var now: Dictionary = stats()
	var all: Dictionary = totals()
	var fresh: Array[AchievementData] = []
	for def in LIST.items:
		if not is_done(def.id) and AchievementRules.is_done(def, now, all):
			_store()["done"].append(String(def.id))
			fresh.append(def)
			achieved.emit(def)
	# 새로 달성한 것은 알림에 "+N 재화"가 붙는다. 그 밖(옛 세이브 소급)은 합쳐서 알림 한 번.
	var retro: int = _pay_rewards()
	for def in fresh:
		retro -= def.reward_currency
	if retro > 0:
		_toast.show_reward(retro)
	if save:
		SaveManager.save()
	return fresh


## 달성했지만 아직 안 준 업적 재화를 준다(새 달성과 옛 세이브 소급 모두, 업적마다 한 번). 준 합을 돌려준다.
func _pay_rewards() -> int:
	var paid: Array = _store()["paid"]
	var total: int = 0
	for def in LIST.items:
		if def.reward_currency > 0 and is_done(def.id) and not paid.has(String(def.id)):
			paid.append(String(def.id))
			total += def.reward_currency
	if total > 0:
		SaveManager.add_currency(total)
	return total


## 판이 끝났을 때(RunManager). 기록을 고치고 달성을 확인한 뒤 저장한다.
func record_run(mode: GameMode, victory: bool, tier: int, clear_time: float, kills: int, stage_index: int) -> void:
	var store: Dictionary = _store()
	store["stats"] = AchievementRules.after_run(store["stats"], mode.tier_count > 0, mode.stage_spec != null and not mode.endless, victory, tier, clear_time, kills, stage_index)
	if mode.tier_count > 0 and victory and SaveManager.get_equipped_accessories().is_empty():
		store["stats"][AchievementRules.NO_GEAR_RUSH] = 1.0
	check(true)


## 무한 모드 판이 끝났을 때(RunManager, 나가기 포함). 기록을 고치고 달성을 확인한 뒤 저장한다.
func record_endless(start: int, cleared: int, kills: int, fell_first: bool) -> void:
	_store()["stats"] = AchievementRules.after_endless(_store()["stats"], start, cleared, kills, fell_first)
	check(true)


## 연습장에서는 세지 않는다(허수아비로 쌓을 수 없게).
func _bump(stat: String, value: float) -> void:
	if RunManager.training:
		return
	var s: Dictionary = _store()["stats"]
	if value > float(s.get(stat, 0.0)):
		s[stat] = value
		check()


func _on_combo_landed(multiplier: float, _at: Vector2) -> void:
	_bump(AchievementRules.BEST_MULT, multiplier)


## 처치 수는 판 끝(record_run)에 달성을 확인한다(적이 많을 때 처치마다 확인하지 않게).
func _on_enemy_died(data: EnemyData, _at: Vector2) -> void:
	var s: Dictionary = _store()["stats"]
	s[AchievementRules.TOTAL_KILLS] = float(s.get(AchievementRules.TOTAL_KILLS, 0.0)) + 1.0
	if data != null and data.is_boss:
		if not _hurt_in_wave:
			_bump(AchievementRules.NO_HIT_BOSS, 1.0)
		if _hp_ratio > 0.0 and _hp_ratio <= 0.1:
			_bump(AchievementRules.LOW_HP_BOSS, 1.0)


func _on_arena_ready() -> void:
	_run_reactions = 0
	_hp_ratio = 1.0


func _on_wave_started(_index: int, _total: int, _wave: WaveData) -> void:
	_hurt_in_wave = false
	_skill_in_wave = false


## 스킬 없이(평타만) 웨이브를 깼다.
func _on_wave_cleared(_index: int) -> void:
	if not _skill_in_wave:
		_bump(AchievementRules.BASIC_ONLY, 1.0)


## 보스 전리품(장신구 또는 전리품 스킬 조각)을 주우면 알림.
func _on_loot_picked(item: Resource) -> void:
	var acc: AccessoryData = item as AccessoryData
	if acc != null and acc.boss_trophy:
		_toast.show_trophy(acc.display_name)
	elif item is SkillData and (item as SkillData).is_trophy():
		_toast.show_trophy((item as SkillData).display_name)


## 완벽 회피 횟수(누적). 드물어서 바로 달성을 확인한다.
func _on_perfect_dodge(_at: Vector2) -> void:
	if RunManager.training:
		return
	var s: Dictionary = _store()["stats"]
	s[AchievementRules.DODGES] = float(s.get(AchievementRules.DODGES, 0.0)) + 1.0
	check()


func _on_combo_boosted(_chain: int, level: int) -> void:
	_bump(AchievementRules.BOOST, level)


func _on_reaction_seen(reaction_id: String) -> void:
	if RunManager.training:
		return
	# 반응은 자주 터지니 한 판 반응 수는 10번마다만 달성을 확인한다.
	_run_reactions += 1
	var s: Dictionary = _store()["stats"]
	s[AchievementRules.RUN_REACTIONS] = maxf(float(s.get(AchievementRules.RUN_REACTIONS, 0.0)), _run_reactions)
	var seen: Array = _store()["reactions"]
	if not seen.has(reaction_id):
		seen.append(reaction_id)
		check()
	elif _run_reactions % 10 == 0:
		check()
