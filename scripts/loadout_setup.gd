class_name LoadoutSetup
extends RefCounted
# 순수 함수: 영구 스킬 칸 장착(메인 화면). 장착 = 칸마다 {"skill": 스킬 id, "rune": 룬 id} 목록(세이브 loadout).
# 규칙: 해금한 스킬만, 한 스킬은 한 칸에만, 룬은 칸마다 하나이고 박을 때 보관함에서 소비된다(빼거나 바꾸면 사라진다). 룬은 스킬이 있는 칸에만.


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


## 고유 속성 스킬(element_locked)은 한 구성에 하나만. slot 말고 다른 칸에 다른 고유 속성 스킬이 있으면 true(그 스킬을 slot에 끼울 수 없다).
static func locked_taken(entries: Array, slot: int, skill: SkillData, skills: Array[SkillData]) -> bool:
	if not skill.element_locked:
		return false
	for i in entries.size():
		if i == slot or entries[i]["skill"] == String(skill.id):
			continue
		for s in skills:
			if s.element_locked and String(s.id) == entries[i]["skill"]:
				return true
	return false


## 이 장착 변경으로 사라지는 룬 id(없으면 ""). skill_id가 ""이면 slot을 비우는 것, 아니면 그 스킬을 slot에 끼우는 것.
## 같은 칸에서 다른 스킬로 바꾸면 룬은 칸에 남는다. 칸을 비우거나 스킬을 다른 칸에서 옮겨 오면 룬은 사라진다.
static func lost_rune(entries: Array, slot: int, skill_id: String) -> String:
	if slot < 0 or slot >= entries.size():
		return ""
	if skill_id == "":
		return entries[slot]["rune"]
	for i in entries.size():
		if i != slot and entries[i]["skill"] == skill_id and entries[i]["rune"] != "":
			return entries[i]["rune"]
	return ""


## 칸에 룬을 박는다(보관함에서 1개 소비). 이미 박힌 룬은 사라진다. rune_id가 ""이면 박힌 룬만 부순다.
## added = 이번 편집에서 새로 박은 룬이 있는 칸 번호(칸 번호 → true). 그 룬은 빼거나 바꿀 때 보관함으로 돌아온다(적용 전에는 룬이 사라지지 않는다). 저장 전부터 박혀 있던 룬(added에 없음)만 사라진다.
## 같은 칸에서 스킬을 바꿔도 룬은 칸에 남으므로 구분은 스킬이 아니라 added로 한다.
## 스킬이 없는 칸, 같은 룬, 보관함에 없는 룬이면 바꾸지 않는다. 돌려주는 값: {"entries": 장착, "stash": 룬 보관 개수, "added": 새 added}(입력은 그대로).
static func equip_rune(entries: Array, slot: int, rune_id: String, stash_runes: Dictionary, added: Dictionary = {}) -> Dictionary:
	var out: Array = entries.duplicate(true)
	var stash: Dictionary = stash_runes.duplicate()
	var new_added: Dictionary = added.duplicate()
	if slot < 0 or slot >= out.size():
		return {"entries": out, "stash": stash, "added": new_added}
	if rune_id == "":
		_refund_new_rune(out, slot, stash, new_added)
		out[slot]["rune"] = ""
	elif out[slot]["skill"] != "" and out[slot]["rune"] != rune_id and stash.get(rune_id, 0) > 0:
		_refund_new_rune(out, slot, stash, new_added)
		stash[rune_id] -= 1
		if stash[rune_id] <= 0:
			stash.erase(rune_id)
		out[slot]["rune"] = rune_id
		new_added[slot] = true
	return {"entries": out, "stash": stash, "added": new_added}


## 그 칸의 룬이 이번 편집에서 새로 박은 것인가. 새 룬은 빼면 돌아오고, 저장돼 있던 룬은 빼고 적용하면 사라진다.
static func rune_is_new(entries: Array, slot: int, added: Dictionary) -> bool:
	return slot >= 0 and slot < entries.size() and entries[slot]["rune"] != "" and added.get(slot, false)


## 이번 편집에서 새로 박은 룬이면 보관함에 돌려주고 added에서 지운다.
static func _refund_new_rune(entries: Array, slot: int, stash: Dictionary, added: Dictionary) -> void:
	if rune_is_new(entries, slot, added):
		var current: String = entries[slot]["rune"]
		stash[current] = stash.get(current, 0) + 1
	added.erase(slot)


## 판 시작 칸: 장착 id를 실제 스킬·룬으로 바꾼다. 해금 안 됐거나 현재 무기(weapon_type)로 못 쓰는 스킬, 모르는 id는 빈 칸, 모르는 룬은 무속성으로 둔다(세이브가 바뀌었어도 안전).
## 룬은 칸에 박혀 있어 보관함 개수와 상관없다. 돌려주는 스킬은 원본(.tres)이다. 부르는 쪽이 복사해서 쓴다.
static func resolve(entries: Array, skills: Array[SkillData], runes: Array[ElementData], unlocked_ids: Array, weapon_type: WeaponData.WeaponType = WeaponData.WeaponType.DEFAULT) -> Array[SkillData]:
	var out: Array[SkillData] = []
	var taken: Dictionary = {}
	var locked_used: bool = false
	for e in entries:
		var skill: SkillData = null
		for s in skills:
			if String(s.id) == e["skill"] and not taken.has(e["skill"]) and SkillUnlock.is_unlocked(s, unlocked_ids) and s.usable_with(weapon_type) and not (s.element_locked and locked_used):
				locked_used = locked_used or s.element_locked
				taken[e["skill"]] = true
				skill = s
				break
		if skill != null and e["rune"] != "":
			for r in runes:
				if String(r.id) == e["rune"]:
					skill = skill.with_element(r)
					break
		out.append(skill)
	return out


## 장착할 수 있는 모든 스킬(스킬 목록 + 조합 결과). 해금 여부는 따로 본다.
static func all_skills(run: RunData) -> Array[SkillData]:
	var out: Array[SkillData] = run.skill_pool.duplicate()
	out.append_array(SkillUnlock.fusion_results(run.fusions))
	out.append_array(run.trophy_skills)
	out.append_array(run.element_skills)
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


## 스킬 조합(run.fusions)으로 얻는 결과 스킬인가(목록에서 원래 스킬과 구분하는 표시용).
static func is_fusion_result(run: RunData, skill: SkillData) -> bool:
	for recipe in run.fusions:
		if recipe != null and recipe.result == skill:
			return true
	return false


## 지금 쓸 수 없는 칸을 비운다: 스킬이 없거나 usable_ids에 없는 칸(다른 무기 전용이거나 해금 전). 그 칸에 박힌 룬은 사라지지 않고 보관함으로 돌려준다.
## 화면에 "비어 있음"으로 보이는데 룬이 남아 있는 칸이 생기지 않게 한다. 돌려주는 값: {"entries": 장착, "stash": 룬 보관 개수}(입력은 그대로).
static func drop_unusable(entries: Array, usable_ids: Array, stash_runes: Dictionary) -> Dictionary:
	var out: Array = entries.duplicate(true)
	var stash: Dictionary = stash_runes.duplicate()
	for e in out:
		if e["skill"] == "" or not usable_ids.has(e["skill"]):
			if e["rune"] != "":
				stash[e["rune"]] = stash.get(e["rune"], 0) + 1
			e["skill"] = ""
			e["rune"] = ""
	return {"entries": out, "stash": stash}
