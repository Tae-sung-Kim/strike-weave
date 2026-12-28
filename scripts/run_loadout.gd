class_name RunLoadout
extends RefCounted
# 판 시작 때 쓸 스킬 풀과 시작 스킬 칸을 정한다(해금·영구 장착·무기 종류 반영). RunManager가 부른다.


## 이번 판 드랍에 나올 수 있는 스킬(해금된 것(조합 스킬은 조합한 뒤부터), 무기에 맞는 것, 영구 강화 단계 적용).
static func skill_pool(run: RunData, weapon_type: WeaponData.WeaponType) -> Array[SkillData]:
	# 조합 스킬은 조합으로 만들어야만(해금) 드랍 풀에 들어가고, 그 뒤에는 조각이 드랍돼 강화할 수 있다(2026-12-16 사용자 결정).
	var all_skills: Array[SkillData] = run.skill_pool.duplicate()
	all_skills.append_array(SkillUnlock.fusion_results(run.fusions))
	var pool: Array[SkillData] = []
	for s in LoadoutSetup.usable(SkillUnlock.available(all_skills, SaveManager.unlocked_skill_ids()), weapon_type):
		pool.append(leveled(s, run))
	return pool


## 메인 화면에서 영구 장착한 스킬(룬 포함)로 시작하는 스킬 칸. 장착이 하나도 없으면 시작 스킬.
static func start_slots(run: RunData, weapon: WeaponData, slot_count: int) -> Array[SkillData]:
	var type: WeaponData.WeaponType = weapon.weapon_type
	var slots: Array[SkillData] = []
	slots.resize(slot_count)
	var equipped: Array[SkillData] = LoadoutSetup.resolve(LoadoutSetup.fit(SaveManager.get_loadout(), slot_count),
		LoadoutSetup.all_skills(run), LoadoutSetup.all_runes(run), SaveManager.unlocked_skill_ids(), type)
	if equipped.all(func(s: SkillData) -> bool: return s == null):
		equipped = LoadoutSetup.usable(run.start_skills, type)
		if equipped.all(func(s: SkillData) -> bool: return s == null):
			equipped = LoadoutSetup.usable(weapon.start_skills, type)
	for i in mini(equipped.size(), slot_count):
		if equipped[i] != null:
			slots[i] = leveled(equipped[i], run)
	return slots


## 세이브의 강화 단계와 고른 옵션을 적용한 복사본.
static func leveled(skill: SkillData, run: RunData) -> SkillData:
	return SkillUpgrade.leveled(skill, SaveManager.get_skill_level(skill), run, SaveManager.get_skill_options(skill, run.option_unlock_levels.size()))


## 장착 화면에 보여 줄 칸: 저장한 장착, 한 번도 장착하지 않았으면 시작 스킬. 빈 칸으로 보이면 하나만 끼웠을 때 나머지 시작 스킬이 사라진다.
static func saved_or_start(run: RunData, weapon: WeaponData, slot_count: int) -> Array:
	var entries: Array = LoadoutSetup.fit(SaveManager.get_loadout(), slot_count)
	if entries.any(func(e: Dictionary) -> bool: return e["skill"] != ""):
		return entries
	var slots: Array[SkillData] = start_slots(run, weapon, slot_count)
	for i in slot_count:
		# 무기 전용 시작 스킬은 아직 해금 전일 수 있다(사야 장착할 수 있다).
		if slots[i] != null and SkillUnlock.is_unlocked(slots[i], SaveManager.unlocked_skill_ids()):
			entries[i]["skill"] = String(slots[i].id)
	return entries
