class_name SaveData
extends RefCounted
# 순수 함수: 세이브 JSON ↔ Dictionary, 버전 변환. 파일 접근은 SaveManager만 한다.
# 구조를 바꾸면 VERSION을 올리고 migrate()에 이전 버전 변환을 한 단계 추가한다.

const VERSION: int = 45
## v39에서 무료가 된 스킬 → 그때까지의 기본 가격(환불용, 고치지 않는다).
const NOW_FREE_SKILLS: Dictionary = {"slam": 150, "pierce_arrow": 180, "burst_arrow": 300, "magic_bolt": 180, "magic_lance": 300, "mana_pulse": 280, "volley": 330}
## v41에서 무료가 된 합성 무기 시작 스킬 → 그때까지의 기본 가격.
const NOW_FREE_FUSED_SKILLS: Dictionary = {"spellblade_slash": 230, "spell_wave": 270, "void_dash": 300, "phantom_blades": 330, "arcane_ricochet": 360, "spirit_ring": 320, "arcane_scatter": 350, "arcane_pierce_shot": 300, "arcane_arrow_rain": 380}
## v40에서 바뀐 스킬 id(속성을 뺀 일반 스킬에 남아 있던 속성 이름).
const RENAMED_SKILLS: Dictionary = {"ice_lance": "magic_lance", "chain_lightning": "magic_chain", "frost_spike": "mana_spike", "poison_arrow": "bleed_arrow", "venom_volley": "bleed_volley", "earth_splitter": "ground_splitter", "gale_slash": "swift_slash"}
## 설정 기본값. 켜기/끄기는 bool, volume·music_volume·sfx_volume은 0~1.
const DEFAULT_SETTINGS: Dictionary = {"shake": true, "hitstop": true, "kill_fx": false, "damage_numbers": true, "dodge_fx": true, "less_skill_fx": false, "fullscreen": false, "volume": 0.3, "muted": false, "music_on": true, "music_volume": 0.5, "sfx_volume": 1.0, "sfx_on": true, "language": "", "keybinds": {}, "padbinds": {}, "colorblind": 0, "tutorial_done": false}
## v31 외형 칸 나누기: 옛 장식 칸에서 머리쓰개·얼굴 칸으로 옮기는 id, 옛날엔 무료였다가 재화 판매가 된 id.
const MOVED_LOOKS: Dictionary = {"headgear": ["crown", "laurel", "horns", "halo", "cat_ears", "headband", "spell_circlet", "scepter_tiara"], "face": ["glasses", "eyepatch", "scar", "scope_lens"]}
const OLD_FREE_LOOKS: Array[String] = ["hairpin", "flower", "earring", "glasses", "eyepatch", "cat_ears", "headband", "twin_tails", "long_hair", "bob", "spiky", "bun"]


static func defaults() -> Dictionary:
	return {"version": VERSION, "currency": 0, "weapon_levels": {}, "unlocked_skills": [], "stash": {"runes": {}, "shards": {}}, "skill_levels": {}, "loadouts": {}, "unlocked_tier": 0, "selected_tier": 0, "mode_tiers": {}, "unlocked_weapons": [], "selected_weapon": "", "selected_look": {"gender": "", "hair": "", "accessory": "", "headgear": "", "face": "", "cloak": "", "gloves": "", "shoes": "", "weapon_skin": "", "outfit": ""}, "owned_looks": [], "upgrade_fails": {}, "weapon_stages": {}, "accessories": [], "equipped_accessories": {}, "skill_options": {}, "records": {}, "achievements": {"done": [], "stats": {}, "reactions": [], "paid": []}, "quests": {"offers": [], "choice": "", "count": 0, "last": ""}, "settings": DEFAULT_SETTINGS.duplicate(true)}


## JSON 문자열 → Dictionary. 깨졌거나 최상위가 객체가 아니면 null.
static func parse(text: String) -> Variant:
	# JSON.parse_string은 깨진 입력에 엔진 오류를 찍는다. 인스턴스 parse는 오류 코드만 돌려준다.
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data if json.data is Dictionary else null


## 옛 버전을 지금 버전으로 올리고 값 타입을 정리한다. 모르는 키는 그대로 둔다(원본은 바꾸지 않음).
static func migrate(data: Dictionary) -> Dictionary:
	# v39 → v40: 스킬 id는 여러 칸(해금·강화·장착·옵션·조각·의뢰·실패 보정)에 있어서 다른 변환보다 먼저 통째로 바꾼다.
	if _non_negative_int(data.get("version", 0)) < 40:
		data = _rename_skills(data)
	var out: Dictionary = data.duplicate(true)
	# v0(version 없음) → v1: currency가 생겼다.
	out["currency"] = _non_negative_int(out.get("currency", 0))
	# v1 → v2: weapon_levels(무기 id → 강화 단계)가 생겼다. 이후 변환은 여기 아래에 버전 순서대로 붙인다.
	var levels: Dictionary = {}
	var raw: Variant = out.get("weapon_levels", {})
	if raw is Dictionary:
		for id in raw:
			levels[str(id)] = _non_negative_int(raw[id])
	out["weapon_levels"] = levels
	# v2 → v3: unlocked_skills(해금한 스킬 id 목록). 문자열만, 중복 없이.
	var unlocked: Array = []
	var raw_unlocked: Variant = out.get("unlocked_skills", [])
	if raw_unlocked is Array:
		for id in raw_unlocked:
			if id is String and not unlocked.has(id):
				unlocked.append(id)
	out["unlocked_skills"] = unlocked
	# v3 → v4: settings(흔들림·히트스톱·전체 화면·음량). 없거나 이상한 값은 기본값, 음량은 0~1로 자른다.
	var settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
	var raw_settings: Variant = out.get("settings", {})
	if raw_settings is Dictionary:
		# v35 → v36: less_skill_fx(스킬 연출 줄이기). 옛 세이브는 꺼짐.
		for key in ["shake", "hitstop", "kill_fx", "damage_numbers", "dodge_fx", "less_skill_fx", "fullscreen", "muted", "music_on", "sfx_on"]:
			if raw_settings.get(key) is bool:
				settings[key] = raw_settings[key]
		# v37 → v38: music_on·music_volume·sfx_on(배경음·효과음 따로). 옛 세이브는 켜짐.
		# v41 → v42: sfx_volume(효과음 음량 막대). 옛 세이브는 1.0(지금까지와 같은 크기).
		for key in ["volume", "music_volume", "sfx_volume"]:
			var volume: Variant = raw_settings.get(key)
			if volume is int or volume is float:
				settings[key] = clampf(float(volume), 0.0, 1.0)
		# v29 → v30: muted(음량 값은 두고 소리만 끈다). 기본 음량은 0.3(이미 저장된 음량은 그대로).
		# v4 → v5: language("" = OS 언어 따름). 모르는 언어 코드는 "".
		var language: Variant = raw_settings.get("language")
		if language is String and GameSettings.LANGUAGES.has(language):
			settings["language"] = language
		# v23 → v24: keybinds(액션 → 키), colorblind(0 끔 · 1 적색약 · 2 녹색약 · 3 청색약), tutorial_done(첫 판 안내를 마쳤는가).
		settings["keybinds"] = Keybinds.clean(raw_settings.get("keybinds"))
		# v24 → v25: padbinds(패드 동작 → 버튼 번호).
		settings["padbinds"] = Padbinds.clean(raw_settings.get("padbinds"))
		var cb: Variant = raw_settings.get("colorblind")
		if cb is int or cb is float:
			settings["colorblind"] = clampi(int(cb), 0, 3)
		if raw_settings.get("tutorial_done") is bool:
			settings["tutorial_done"] = raw_settings["tutorial_done"]
	out["settings"] = settings
	# v5 → v6: stash(판에서 모은 룬 개수, 스킬 조각 개수). 문자열 id → 0 이상 정수만 남긴다. (옛 unlocked_runes는 v14에서 지움: 룬은 보관함 소비 체계라 안 쓴다)
	out.erase("unlocked_runes")
	var stash: Dictionary = {"runes": {}, "shards": {}}
	var raw_stash: Variant = out.get("stash", {})
	if raw_stash is Dictionary:
		for kind in ["runes", "shards"]:
			var counts: Variant = raw_stash.get(kind, {})
			if counts is Dictionary:
				for id in counts:
					var n: int = _non_negative_int(counts[id])
					if n > 0:
						stash[kind][str(id)] = n
	out["stash"] = stash
	# v6 → v7: skill_levels(스킬 id → 영구 강화 단계). 1 이상 정수만.
	var skill_levels: Dictionary = {}
	var raw_levels: Variant = out.get("skill_levels", {})
	if raw_levels is Dictionary:
		for id in raw_levels:
			var lv: int = _non_negative_int(raw_levels[id])
			if lv > 0:
				skill_levels[str(id)] = lv
	out["skill_levels"] = skill_levels
	# v7 → v8: loadout(영구 스킬 칸. 칸마다 {"skill": 스킬 id, "rune": 룬 id}, 빈 칸은 ""). 옛 칸 목록 하나(v12에서 무기별 loadouts로 바뀜).
	var loadout: Array = _clean_loadout(out.get("loadout", []))
	# v8 → v9: unlocked_tier(열린 최고 도전 단계)와 selected_tier(고른 단계). 0 이상 정수.
	out["unlocked_tier"] = _non_negative_int(out.get("unlocked_tier", 0))
	out["selected_tier"] = mini(_non_negative_int(out.get("selected_tier", 0)), out["unlocked_tier"])
	# v9 → v10: unlocked_weapons(산 무기 id)와 selected_weapon(쓰는 무기 id, 비면 기본 무기).
	var unlocked_weapons: Array = []
	var raw_weapons: Variant = out.get("unlocked_weapons", [])
	if raw_weapons is Array:
		for id in raw_weapons:
			if id is String and not unlocked_weapons.has(id):
				unlocked_weapons.append(id)
	out["unlocked_weapons"] = unlocked_weapons
	var selected_weapon: Variant = out.get("selected_weapon", "")
	out["selected_weapon"] = selected_weapon if selected_weapon is String else ""
	# v10 → v11: 룬은 칸에 박을 때 보관함에서 소비된다. 옛 세이브에 이미 박혀 있던 룬은 보관함 개수에서 한 번 뺀다(0 아래로는 안 내려감).
	if _non_negative_int(data.get("version", 0)) < 11:
		for e in loadout:
			if e["rune"] != "":
				var left: int = stash["runes"].get(e["rune"], 0) - 1
				if left > 0:
					stash["runes"][e["rune"]] = left
				else:
					stash["runes"].erase(e["rune"])
	# v11 → v12: loadouts(무기 id → 칸 목록). 옛 loadout은 지금 쓰는 무기(없으면 기본 무기)의 칸으로만 옮긴다.
	var loadouts: Dictionary = {}
	var raw_loadouts: Variant = out.get("loadouts", {})
	if raw_loadouts is Dictionary:
		for id in raw_loadouts:
			if id is String:
				loadouts[id] = _clean_loadout(raw_loadouts[id])
	if _non_negative_int(data.get("version", 0)) < 12 and not loadout.is_empty():
		loadouts[out["selected_weapon"] if out["selected_weapon"] != "" else "default"] = loadout
	out.erase("loadout")
	out["loadouts"] = loadouts
	# v14 → v15 → v16: selected_look. v15는 문자열 하나(통째 외형 id), v16은 부위별 {gender, hair, accessory}.
	out["selected_look"] = _look_selection(out.get("selected_look", {}))
	# v31 → v32: 머리 모양도 일부만 무료. 이제 재화로 사야 하는 옛 무료 외형(머리·장식)을 쓰고 있었으면 산 것으로 둔다.
	out["owned_looks"] = _string_list(out.get("owned_looks", []))
	if _non_negative_int(data.get("version", 0)) < 32:
		for worn in out["selected_look"].values():
			if OLD_FREE_LOOKS.has(worn) and not out["owned_looks"].has(worn):
				out["owned_looks"].append(worn)
	# v30 → v31: 외형 부위 9칸(머리쓰개·얼굴 등)과 산 외형(owned_looks). 옛 장식 칸의 머리쓰개·얼굴 장식은 제 칸으로 옮긴다.
	if _non_negative_int(data.get("version", 0)) < 31:
		var old: String = out["selected_look"]["accessory"]
		for key in MOVED_LOOKS:
			if MOVED_LOOKS[key].has(old):
				out["selected_look"][key] = old
				out["selected_look"]["accessory"] = ""
	# v32 → v33: 얼굴 칸을 장식 칸에 합침. 얼굴 장식만 쓰고 있었으면 장식 칸으로 옮긴다(둘 다 쓰고 있었으면 장식 칸 것을 남긴다).
	if _non_negative_int(data.get("version", 0)) < 33:
		var face: String = out["selected_look"]["face"]
		if face != "" and out["selected_look"]["accessory"] == "":
			out["selected_look"]["accessory"] = face
		out["selected_look"]["face"] = ""
	# v16 → v17: upgrade_fails(연속 실패 횟수, "w:무기id"·"s:스킬id" → 0 이상 정수).
	var fails: Dictionary = {}
	var raw_fails: Variant = out.get("upgrade_fails", {})
	if raw_fails is Dictionary:
		for key in raw_fails:
			if _non_negative_int(raw_fails[key]) > 0:
				fails[str(key)] = _non_negative_int(raw_fails[key])
	out["upgrade_fails"] = fails
	# v17 → v18: weapon_stages(무기 id → {unlocked: 열린 마지막 단계 1 이상, selected: 고른 시작 단계 0 이상}).
	var stages: Dictionary = {}
	var raw_stages: Variant = out.get("weapon_stages", {})
	if raw_stages is Dictionary:
		for id in raw_stages:
			var e: Variant = raw_stages[id]
			if id is String and e is Dictionary:
				var top: int = maxi(1, _non_negative_int(e.get("unlocked", 1)))
				# v33 → v34: 무한 모드 진행(endless_*)과 두 모드 공유 첫 클리어 보너스(bonus, 옛 세이브는 열린 단계 - 1까지 받은 것으로).
				stages[id] = {"unlocked": top, "selected": _non_negative_int(e.get("selected", 0)), "bonus": _non_negative_int(e.get("bonus", top - 1)), "endless_best": _non_negative_int(e.get("endless_best", 0)), "endless_top": maxi(1, _non_negative_int(e.get("endless_top", 1))), "endless_pick": _non_negative_int(e.get("endless_pick", 0))}
	out["weapon_stages"] = stages
	# v20 → v21: skill_options(스킬 id → 고른 옵션 id).
	var picked: Dictionary = {}
	var raw_picked: Variant = out.get("skill_options", {})
	if raw_picked is Dictionary:
		for id in raw_picked:
			if id is String and raw_picked[id] is String and raw_picked[id] != "":
				picked[id] = raw_picked[id]
	out["skill_options"] = picked
	# v19 → v20: accessories(장신구 id → 레벨), equipped_accessories(부위 키 → id).
	# v26 → v27: 장신구가 낱개(랜덤 수치·옵션)가 됐다. accessories = 낱개 배열, equipped_accessories = {부위 키: uid}. 옛 레벨은 수치 위치로 바꾼다.
	var acc: Dictionary = AccessoryItems.clean(out.get("accessories", []), out.get("equipped_accessories", {}))
	out["accessories"] = acc["items"]
	out["equipped_accessories"] = acc["equipped"]
	# v18 → v19: 무한 웨이브 모드 폐지(endless_unlocked, best_endless_wave 삭제).
	out.erase("endless_unlocked")
	out.erase("best_endless_wave")
	# v21 → v22: records(모드 키 → 상위 판 기록 목록).
	out["records"] = RunRecords.clean(out.get("records", {}))
	# v25 → v26: 보스 러시 기록 시간이 보스별 시간에서 판 전체 시간으로 바뀌었다. 옛 기록은 비교가 안 되니 버린다.
	if int(data.get("version", 0)) < 26:
		for key in out["records"].keys():
			if str(key).begins_with("MODE_BOSS_RUSH"):
				out["records"].erase(key)
	# v22 → v23: 기록에 time(깬 단계 시간)과 무기별 목록("모드#무기")이 생겼다. 위 정리가 time 없는 옛 기록을 시간 모름으로 채운다.
	# v27 → v28: mode_tiers(자기 단계를 가진 모드의 단계 진행, 모드 이름 → {"unlocked_tier", "selected_tier"}). 보스 러시 각성이 단계 모드 시련과 따로 열린다.
	var mode_tiers: Dictionary = {}
	var raw_tiers: Variant = out.get("mode_tiers", {})
	if raw_tiers is Dictionary:
		for key in raw_tiers:
			if raw_tiers[key] is Dictionary:
				var unlocked_mode: int = _non_negative_int(raw_tiers[key].get("unlocked_tier", 0))
				mode_tiers[str(key)] = {"unlocked_tier": unlocked_mode, "selected_tier": mini(_non_negative_int(raw_tiers[key].get("selected_tier", 0)), unlocked_mode)}
	out["mode_tiers"] = mode_tiers
	# v28 → v29: achievements(달성한 업적 id, 기록 값, 본 반응 키).
	# v34 → v35: paid(재화 보상을 이미 받은 업적 id). 옛 세이브는 비어 있어 달성한 업적 재화를 한 번 소급해 받는다.
	var ach: Dictionary = {"done": [], "stats": {}, "reactions": [], "paid": []}
	var raw_ach: Variant = out.get("achievements", {})
	if raw_ach is Dictionary:
		for list_key in ["done", "reactions", "paid"]:
			var raw_list: Variant = raw_ach.get(list_key, [])
			if raw_list is Array:
				for v in raw_list:
					if v is String and not ach[list_key].has(v):
						ach[list_key].append(v)
		var raw_stats: Variant = raw_ach.get("stats", {})
		if raw_stats is Dictionary:
			for k in raw_stats:
				if raw_stats[k] is float or raw_stats[k] is int:
					ach["stats"][str(k)] = maxf(0.0, float(raw_stats[k]))
	# v34에서 무한 모드 업적(endless_*)은 달성 즉시 재화를 받았다. 소급에서 두 번 받지 않게 받은 것으로 둔다.
	if int(data.get("version", 0)) == 34:
		for id in ach["done"]:
			if id.begins_with("endless_") and not ach["paid"].has(id):
				ach["paid"].append(id)
	out["achievements"] = ach
	# v36 → v37: quests(지금 나와 있는 의뢰와 고른 것).
	out["quests"] = _clean_quests(out.get("quests", {}))
	# v38 → v39, v40 → v41(합성 무기): 무기 시작 스킬이 무료가 됐다. 산 적이 있으면 그때의 기본 가격을 돌려주고, 다른 스킬 가격을 올리는 산 개수에서 뺀다.
	for step in [[39, NOW_FREE_SKILLS], [41, NOW_FREE_FUSED_SKILLS]]:
		if _non_negative_int(data.get("version", 0)) >= step[0]:
			continue
		for id in step[1]:
			if out["unlocked_skills"].has(id):
				out["unlocked_skills"].erase(id)
				out["currency"] = mini(MAX_VALUE, out["currency"] + step[1][id])
	out["version"] = VERSION
	return out


## 안쪽 키와 글자까지 옛 스킬 id를 새 id로 바꾼 복사본("s:스킬" 같은 앞말이 붙은 키도).
static func _rename_skills(value: Variant) -> Variant:
	if value is Dictionary:
		var out: Dictionary = {}
		for k in value:
			out[_rename_skills(k)] = _rename_skills(value[k])
		return out
	if value is Array:
		return value.map(_rename_skills)
	if value is String:
		for id in RENAMED_SKILLS:
			value = value.replace(id, RENAMED_SKILLS[id])
	return value


static func stringify(data: Dictionary) -> String:
	return JSON.stringify(data, "\t")


## 손으로 고친 파일이 터뜨리지 못하게 정수 값의 상한.
const MAX_VALUE: int = 999_999_999


## JSON 숫자는 float로 읽힌다. 숫자가 아니거나 음수, NaN이면 0, 너무 크면 MAX_VALUE.
static func _non_negative_int(value: Variant) -> int:
	if value is int:
		return clampi(value, 0, MAX_VALUE)
	if value is float and not is_nan(value):
		return int(clampf(value, 0.0, float(MAX_VALUE)))
	return 0


## 칸 목록 하나를 정리한다: 딕셔너리가 아닌 칸은 빈 칸으로, 최대 16칸.
static func _clean_loadout(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for entry in raw.slice(0, 16):
			var e: Dictionary = {"skill": "", "rune": ""}
			if entry is Dictionary:
				for key in ["skill", "rune"]:
					if entry.get(key, "") is String:
						e[key] = entry.get(key, "")
			out.append(e)
	return out


## v43 → v44: outfit(의상 칸). 옛 세이브는 빈 선택(무기 옷).
## 외형 선택 값을 부위별 딕셔너리로. 옛 문자열(v15 이전 통째 외형)은 비슷한 조합으로 옮긴다. 모르는 값은 빈 선택(각 부위 첫 항목).
static func _look_selection(value: Variant) -> Dictionary:
	var out: Dictionary = {"gender": "", "hair": "", "accessory": "", "headgear": "", "face": "", "cloak": "", "gloves": "", "shoes": "", "weapon_skin": "", "outfit": ""}
	if value is Dictionary:
		for key in out:
			var part: Variant = value.get(key, "")
			if part is String:
				out[key] = part
		return out
	match value:
		"male":
			return out.merged({"gender": "male", "hair": "short_hair", "accessory": "none"}, true)
		"female":
			return out.merged({"gender": "female", "hair": "twin_tails", "accessory": "ribbon"}, true)
		"long_hair":
			return out.merged({"gender": "female", "hair": "long_hair", "accessory": "hairpin"}, true)
		"scarred":
			return out.merged({"gender": "male", "hair": "short_hair", "accessory": "eyepatch"}, true)
	return out


## 의뢰 칸: 제안은 {"id", "reward"} 문자열 쌍만 최대 16개(지금 못 깨서 숨긴 것 포함). 모르는 id는 RunQuests가 걸러 새로 뽑는다.
static func _clean_quests(value: Variant) -> Dictionary:
	var out: Dictionary = {"offers": [], "choice": "", "count": 0, "last": ""}
	if not value is Dictionary:
		return out
	var raw: Variant = value.get("offers")
	if raw is Array:
		for o in raw.slice(0, 16):
			if o is Dictionary and o.get("id") is String and o.get("reward") is String:
				var offer: Dictionary = {"id": o["id"], "reward": o["reward"]}
				# v44 → v45: from(어려운 의뢰를 세는 단계), last(방금 깬 의뢰). 옛 세이브의 from은 RunQuests가 채운다.
				if _non_negative_int(o.get("from")) > 0:
					offer["from"] = _non_negative_int(o["from"])
				out["offers"].append(offer)
	if value.get("choice") is String:
		out["choice"] = value["choice"]
	if value.get("last") is String:
		out["last"] = value["last"]
	# v42 → v43: count(고른 의뢰의 지금까지 횟수). 옛 세이브는 0.
	var count: Variant = value.get("count")
	if count is int or count is float:
		out["count"] = clampi(int(count), 0, MAX_VALUE)
	return out


## 문자열만 남긴 목록(겹치는 것은 하나만).
static func _string_list(value: Variant) -> Array:
	var out: Array = []
	if value is Array:
		for item in value:
			if item is String and not out.has(item):
				out.append(item)
	return out
