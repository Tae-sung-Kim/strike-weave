class_name LoadoutSetup
extends RefCounted
# 순수 함수: 영구 스킬 칸 장착(메인 화면). 장착 = 칸마다 {"skill": 스킬 id, "rune": 룬 id} 목록(세이브 loadout).
# 규칙: 해금한 스킬만, 한 스킬은 한 칸에만, 룬은 보관함 개수만큼만(끼워도 소비되지 않고, 칸마다 하나). 룬은 스킬이 있는 칸에만.


static func empty(slot_count: int) -> Array:
	var out: Array = []
	for i in slot_count:
		out.append({"skill": "", "rune": ""})
	return out


## entries를 slot_count칸으로 맞춘 복사본(모자라면 빈 칸을 채우고 넘치면 자른다).
static func fit(entries: Array, slot_count: int) -> Array:
	var out: Array = empty(slot_count)
	for i in mini(entries.size(), slot_count):
		out[i] = {"skill": str(entries[i].get("skill", "")), "rune": str(entries[i].get("rune", ""))}
	return out


## 칸에 스킬을 끼운다(다른 칸에 있던 같은 스킬은 비운다). 빈 id면 칸을 비운다. 칸이 비면 룬도 빠진다.
static func equip_skill(entries: Array, slot: int, skill_id: String) -> Array:
	var out: Array = entries.duplicate(true)
	if slot < 0 or slot >= out.size():
		return out
	if skill_id != "":
		for e in out:
			if e["skill"] == skill_id:
				e["skill"] = ""
				e["rune"] = ""
	out[slot]["skill"] = skill_id
	if skill_id == "":
		out[slot]["rune"] = ""
	return out


## 룬이 남아 있나: 보관 개수에서 (이 칸 말고) 다른 칸이 쓰는 개수를 뺀 값.
static func rune_available(entries: Array, slot: int, rune_id: String, stash_runes: Dictionary) -> int:
	var used: int = 0
	for i in entries.size():
		if i != slot and entries[i]["rune"] == rune_id:
			used += 1
	return stash_runes.get(rune_id, 0) - used


## 칸에 룬을 끼운다(빈 id면 뺀다). 스킬이 없는 칸이거나 룬이 모자라면 바꾸지 않고 그대로 돌려준다.
static func equip_rune(entries: Array, slot: int, rune_id: String, stash_runes: Dictionary) -> Array:
	var out: Array = entries.duplicate(true)
	if slot < 0 or slot >= out.size():
		return out
	if rune_id == "":
		out[slot]["rune"] = ""
	elif out[slot]["skill"] != "" and rune_available(entries, slot, rune_id, stash_runes) > 0:
		out[slot]["rune"] = rune_id
	return out


## 판 시작 칸: 장착 id를 실제 스킬·룬으로 바꾼다. 해금 안 됐거나 현재 무기(weapon_type)로 못 쓰는 스킬, 모르는 id, 모자란 룬은 빈 칸·무속성으로 둔다(세이브가 바뀌었어도 안전).
## 돌려주는 스킬은 원본(.tres)이다. 부르는 쪽이 복사해서 쓴다.
static func resolve(entries: Array, skills: Array[SkillData], runes: Array[ElementData], unlocked_ids: Array, stash_runes: Dictionary, weapon_type: WeaponData.WeaponType = WeaponData.WeaponType.DEFAULT) -> Array[SkillData]:
	var out: Array[SkillData] = []
	var used: Dictionary = {}
	var taken: Dictionary = {}
	for e in entries:
		var skill: SkillData = null
		for s in skills:
			if String(s.id) == e["skill"] and not taken.has(e["skill"]) and SkillUnlock.is_unlocked(s, unlocked_ids) and s.usable_with(weapon_type):
				taken[e["skill"]] = true
				skill = s
				break
		if skill != null and e["rune"] != "" and used.get(e["rune"], 0) < stash_runes.get(e["rune"], 0):
			for r in runes:
				if String(r.id) == e["rune"]:
					skill = skill.with_element(r)
					used[e["rune"]] = used.get(e["rune"], 0) + 1
					break
		out.append(skill)
	return out


## 장착할 수 있는 모든 스킬(스킬 목록 + 조합 결과). 해금 여부는 따로 본다.
static func all_skills(run: RunData) -> Array[SkillData]:
	var out: Array[SkillData] = run.skill_pool.duplicate()
	out.append_array(SkillUnlock.fusion_results(run.fusions))
	return out


## 보관함에 나올 수 있는 모든 룬(기본 드랍 룬 + 합성표의 재료·결과).
static func all_runes(run: RunData) -> Array[ElementData]:
	var out: Array[ElementData] = run.drop_runes.duplicate()
	for r in run.rune_fusions:
		if r == null:
			continue
		for e in [r.a, r.b, r.result]:
			if e != null and not out.has(e):
				out.append(e)
	return out


## skills 중 weapon_type으로 쓸 수 있는 것만(순서 유지).
static func usable(skills: Array[SkillData], weapon_type: WeaponData.WeaponType) -> Array[SkillData]:
	var out: Array[SkillData] = []
	for s in skills:
		if s != null and s.usable_with(weapon_type):
			out.append(s)
	return out
