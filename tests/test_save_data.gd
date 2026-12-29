extends GutTest
# SaveData: 세이브 파싱·버전 변환.


func test_defaults() -> void:
	assert_eq(SaveData.defaults(), {"version": SaveData.VERSION, "currency": 0, "weapon_levels": {}, "unlocked_skills": [], "stash": {"runes": {}, "shards": {}}, "skill_levels": {}, "loadouts": {}, "unlocked_tier": 0, "selected_tier": 0, "mode_tiers": {}, "unlocked_weapons": [], "selected_weapon": "", "selected_look": {"gender": "", "hair": "", "accessory": "", "headgear": "", "face": "", "cloak": "", "gloves": "", "shoes": "", "weapon_skin": "", "outfit": ""}, "owned_looks": [], "upgrade_fails": {}, "weapon_stages": {}, "accessories": [], "equipped_accessories": {}, "skill_options": {}, "records": {}, "achievements": {"done": [], "stats": {}, "reactions": [], "paid": []}, "quests": {"offers": [], "choice": "", "count": 0, "last": ""}, "settings": SaveData.DEFAULT_SETTINGS})


func test_parse_broken_returns_null() -> void:
	assert_null(SaveData.parse(""))
	assert_null(SaveData.parse("{not json"))
	assert_null(SaveData.parse("[1, 2]"), "최상위가 배열")


func test_roundtrip() -> void:
	var d: Dictionary = {"version": SaveData.VERSION, "selected_look": {"gender": "female", "hair": "long_hair", "accessory": "none", "headgear": "", "face": "", "cloak": "", "gloves": "", "shoes": "", "weapon_skin": "", "outfit": ""}, "owned_looks": [], "unlocked_weapons": ["staff"], "selected_weapon": "staff", "unlocked_tier": 1, "selected_tier": 1, "mode_tiers": {}, "loadouts": {"staff": [{"skill": "slam", "rune": "fire"}]}, "skill_levels": {"slam": 2}, "currency": 42, "weapon_levels": {"default": 3}, "unlocked_skills": ["dash_slash"], "stash": {"runes": {"fire": 2}, "shards": {"slam": 3}}, "upgrade_fails": {}, "weapon_stages": {}, "accessories": [], "equipped_accessories": {}, "skill_options": {}, "records": {}, "achievements": {"done": [], "stats": {}, "reactions": [], "paid": []}, "quests": {"offers": [], "choice": "", "count": 0, "last": ""}, "settings": {"shake": false, "hitstop": true, "kill_fx": false, "damage_numbers": true, "dodge_fx": true, "less_skill_fx": true, "fullscreen": true, "volume": 0.5, "muted": true, "music_on": false, "music_volume": 0.2, "sfx_volume": 0.6, "sfx_on": false, "language": "en", "keybinds": {}, "padbinds": {}, "colorblind": 0, "tutorial_done": false}}
	assert_eq(SaveData.migrate(SaveData.parse(SaveData.stringify(d))), d)


func test_migrate_v0_adds_fields_keeps_unknown() -> void:
	var out: Dictionary = SaveData.migrate({"future_key": "x"})
	assert_eq(out["version"], SaveData.VERSION)
	assert_eq(out["currency"], 0)
	assert_eq(out["future_key"], "x")


func test_migrate_sanitizes_currency() -> void:
	assert_eq(SaveData.migrate({"version": 1, "currency": 12.0})["currency"], 12)
	assert_eq(SaveData.migrate({"version": 1, "currency": -5})["currency"], 0)
	assert_eq(SaveData.migrate({"version": 1, "currency": "abc"})["currency"], 0)


func test_migrate_does_not_change_input() -> void:
	var d: Dictionary = {"currency": -1}
	SaveData.migrate(d)
	assert_eq(d, {"currency": -1})


func test_migrate_v1_to_v2() -> void:
	var out: Dictionary = SaveData.migrate({"version": 1, "currency": 7})
	assert_eq(out, {"version": SaveData.VERSION, "currency": 7, "weapon_levels": {}, "unlocked_skills": [], "stash": {"runes": {}, "shards": {}}, "skill_levels": {}, "loadouts": {}, "unlocked_tier": 0, "selected_tier": 0, "mode_tiers": {}, "unlocked_weapons": [], "selected_weapon": "", "selected_look": {"gender": "", "hair": "", "accessory": "", "headgear": "", "face": "", "cloak": "", "gloves": "", "shoes": "", "weapon_skin": "", "outfit": ""}, "owned_looks": [], "upgrade_fails": {}, "weapon_stages": {}, "accessories": [], "equipped_accessories": {}, "skill_options": {}, "records": {}, "achievements": {"done": [], "stats": {}, "reactions": [], "paid": []}, "quests": {"offers": [], "choice": "", "count": 0, "last": ""}, "settings": SaveData.DEFAULT_SETTINGS})


func test_migrate_sanitizes_weapon_levels() -> void:
	assert_eq(SaveData.migrate({"weapon_levels": {"default": 2.0, "bad": "x", "neg": -3}})["weapon_levels"], {"default": 2, "bad": 0, "neg": 0})
	assert_eq(SaveData.migrate({"weapon_levels": [1, 2]})["weapon_levels"], {}, "객체가 아니면 비움")


func test_migrate_v2_to_v3_unlocked() -> void:
	var out: Dictionary = SaveData.migrate({"version": 2, "currency": 5, "weapon_levels": {"default": 1}})
	assert_eq(out["unlocked_skills"], [])
	assert_eq(out["weapon_levels"], {"default": 1})
	assert_eq(SaveData.migrate({"unlocked_skills": ["a", 3, "a", "b"]})["unlocked_skills"], ["a", "b"])
	assert_eq(SaveData.migrate({"unlocked_skills": "a"})["unlocked_skills"], [])


func test_migrate_v3_to_v4_settings_default() -> void:
	var out: Dictionary = SaveData.migrate({"version": 3, "currency": 5})
	assert_eq(out["version"], SaveData.VERSION)
	assert_eq(out["settings"], SaveData.DEFAULT_SETTINGS)


func test_migrate_sanitizes_settings() -> void:
	var out: Dictionary = SaveData.migrate({"settings": {"shake": "no", "hitstop": false, "fullscreen": 1, "volume": 7}})
	assert_eq(out["settings"]["shake"], true, "bool 아니면 기본값")
	assert_eq(out["settings"]["hitstop"], false)
	assert_eq(out["settings"]["fullscreen"], false, "숫자 1은 bool 아님")
	assert_eq(out["settings"]["volume"], 1.0, "0~1로 자름")
	assert_eq(SaveData.migrate({"settings": [1]})["settings"], SaveData.DEFAULT_SETTINGS, "사전 아니면 기본값")


func test_migrate_v4_to_v5_language() -> void:
	var settings: Dictionary = {"shake": true, "hitstop": true, "fullscreen": false, "volume": 0.8}
	assert_eq(SaveData.migrate({"version": 4, "settings": settings})["settings"]["language"], "", "없으면 OS 언어")
	settings["language"] = "en"
	assert_eq(SaveData.migrate({"version": 4, "settings": settings})["settings"]["language"], "en")
	settings["language"] = "xx"
	assert_eq(SaveData.migrate({"settings": settings})["settings"]["language"], "", "모르는 언어는 자동")


func test_migrate_v5_to_v6_stash_and_runes() -> void:
	var out: Dictionary = SaveData.migrate({"version": 5, "currency": 1})
	assert_eq(out["version"], SaveData.VERSION)
	assert_eq(out["skill_levels"], {})
	assert_eq(out["stash"], {"runes": {}, "shards": {}})
	assert_false(out.has("unlocked_runes"), "옛 키는 지운다")


func test_migrate_sanitizes_stash() -> void:
	var raw: Dictionary = {"stash": {"runes": {"fire": 2, "water": -1, "bolt": "x", "ice": 0}, "shards": [1]}, "unlocked_runes": ["a", 5, "a"]}
	var out: Dictionary = SaveData.migrate(raw)
	assert_eq(out["stash"]["runes"], {"fire": 2}, "음수·문자·0은 버림")
	assert_eq(out["stash"]["shards"], {}, "사전 아니면 빈 값")
	assert_false(out.has("unlocked_runes"))


func test_migrate_v10_subtracts_equipped_runes_once() -> void:
	var old: Dictionary = {"version": 10, "loadout": [{"skill": "a", "rune": "fire"}, {"skill": "b", "rune": "water"}], "stash": {"runes": {"fire": 2, "water": 1}, "shards": {}}}
	var out: Dictionary = SaveData.migrate(old)
	assert_eq(out["stash"]["runes"], {"fire": 1}, "박혀 있던 룬만큼 보관함에서 뺌, 0이면 사라짐")
	assert_eq(SaveData.migrate(out)["stash"]["runes"], {"fire": 1}, "다시 변환해도 또 빼지 않음")


func test_migrate_v11_loadout_goes_to_selected_weapon() -> void:
	var old: Dictionary = {"version": 11, "selected_weapon": "bow", "loadout": [{"skill": "a", "rune": "fire"}]}
	var out: Dictionary = SaveData.migrate(old)
	assert_eq(out["loadouts"], {"bow": [{"skill": "a", "rune": "fire"}]}, "쓰던 무기 칸으로만")
	assert_false(out.has("loadout"), "옛 키는 지움")
	var plain: Dictionary = SaveData.migrate({"version": 11, "loadout": [{"skill": "a", "rune": ""}]})
	assert_true(plain["loadouts"].has("default"), "무기를 안 골랐으면 기본 무기")
	assert_eq(SaveData.migrate(out)["loadouts"], out["loadouts"], "다시 변환해도 그대로")


func test_migrate_look_selection() -> void:
	var blank: Dictionary = {"gender": "", "hair": "", "accessory": "", "headgear": "", "face": "", "cloak": "", "gloves": "", "shoes": "", "weapon_skin": "", "outfit": ""}
	assert_eq(SaveData.migrate({"version": 14})["selected_look"], blank)
	var female: Dictionary = SaveData.migrate({"version": 15, "selected_look": "female"})
	assert_eq(female["selected_look"], blank.merged({"gender": "female", "hair": "twin_tails", "accessory": "ribbon"}, true))
	assert_eq(female["owned_looks"], ["twin_tails"], "옛 무료 외형(이제 판매)을 쓰고 있었으면 산 것으로 둔다, 리본은 지금도 무료")
	assert_eq(SaveData.migrate({"version": 15, "selected_look": "scarred"})["selected_look"], blank.merged({"gender": "male", "hair": "short_hair", "accessory": "eyepatch"}, true), "얼굴 장식은 장식 칸으로(v33)")
	assert_eq(SaveData.migrate({"version": 15, "selected_look": 3})["selected_look"], blank, "모르는 값은 기본")
	assert_eq(SaveData.migrate({"version": 16, "selected_look": {"gender": "female", "hair": 5}})["selected_look"], blank.merged({"gender": "female"}, true))


func test_v31_moves_headgear_and_keeps_owned() -> void:
	var out: Dictionary = SaveData.migrate({"version": 30, "selected_look": {"gender": "male", "hair": "spiky", "accessory": "crown"}, "owned_looks": ["flower", 3, "flower"]})
	assert_eq(out["selected_look"]["headgear"], "crown", "머리쓰개는 제 칸으로")
	assert_eq(out["selected_look"]["accessory"], "", "옛 장식 칸은 비움")
	assert_eq(out["owned_looks"], ["flower", "spiky"], "문자열만, 겹침 없이 + 쓰던 옛 무료 머리")
	assert_eq(SaveData.migrate(out), out, "다시 변환해도 그대로")


func test_migrate_v18_drops_endless_keys() -> void:
	var old: Dictionary = SaveData.defaults()
	old["version"] = 18
	old["endless_unlocked"] = true
	old["best_endless_wave"] = 12
	var out: Dictionary = SaveData.migrate(old)
	assert_false(out.has("endless_unlocked"))
	assert_false(out.has("best_endless_wave"))


func test_hand_edited_huge_or_broken_numbers_are_clamped() -> void:
	var out: Dictionary = SaveData.migrate({"currency": 1.0e30, "stash": {"runes": {"fire": 9.9e20, "water": -5, "wind": "lots"}, "shards": {"x": NAN}}})
	assert_eq(out["currency"], SaveData.MAX_VALUE)
	assert_eq(out["stash"]["runes"]["fire"], SaveData.MAX_VALUE)
	assert_false(out["stash"]["runes"].has("water"), "음수는 버린다")
	assert_false(out["stash"]["runes"].has("wind"), "숫자가 아니면 버린다")
	assert_eq(SaveData.migrate({"currency": -50})["currency"], 0)
	assert_eq(SaveData.migrate({"currency": "abc"})["currency"], 0)


func test_migrate_v25_drops_boss_rush_records_only() -> void:
	var row: Dictionary = RunRecords.make("default", 0, 1, 5.0, 3, false, "2026-01-01")
	var old: Dictionary = {"version": 25, "records": {"MODE_BOSS_RUSH#default": [row], "MODE_STAGE#default": [row]}}
	var out: Dictionary = SaveData.migrate(old)
	assert_false(out["records"].has("MODE_BOSS_RUSH#default"))
	assert_true(out["records"].has("MODE_STAGE#default"))
	var fresh: Dictionary = SaveData.migrate({"version": SaveData.VERSION, "records": {"MODE_BOSS_RUSH#default": [row]}})
	assert_true(fresh["records"].has("MODE_BOSS_RUSH#default"))


func test_v30_muted_and_quiet_default_volume() -> void:
	assert_almost_eq(SaveData.DEFAULT_SETTINGS["volume"], 0.3, 0.001, "새 세이브 기본 음량 30%")
	var old: Dictionary = SaveData.migrate({"version": 29, "settings": {"volume": 0.8}})
	assert_eq(old["settings"]["muted"], false, "옛 세이브는 음소거 꺼짐")
	assert_almost_eq(old["settings"]["volume"], 0.8, 0.001, "저장된 음량은 그대로")
	assert_eq(SaveData.migrate({"settings": {"muted": true}})["settings"]["muted"], true)


func test_v33_merges_face_into_accessory() -> void:
	var only_face: Dictionary = SaveData.migrate({"version": 32, "selected_look": {"face": "glasses"}})["selected_look"]
	assert_eq([only_face["accessory"], only_face["face"]], ["glasses", ""], "얼굴만 쓰면 장식 칸으로")
	var both: Dictionary = SaveData.migrate({"version": 32, "selected_look": {"accessory": "ribbon", "face": "glasses"}})["selected_look"]
	assert_eq([both["accessory"], both["face"]], ["ribbon", ""], "둘 다면 장식 칸 것을 남긴다")


func test_v37_quests_are_kept_and_broken_ones_dropped() -> void:
	var good: Dictionary = {"offers": [{"id": "slam", "reward": "rune:fire", "from": 15}], "choice": "slam", "count": 4, "last": "dodge"}
	assert_eq(SaveData.migrate({"version": 37, "quests": good})["quests"], good)
	assert_eq(SaveData.migrate({"version": 37, "quests": {"offers": [3, {"id": 1}], "choice": 5, "count": -3}})["quests"], {"offers": [], "choice": "", "count": 0, "last": ""})


func test_v38_refunds_skills_that_became_free() -> void:
	var old: Dictionary = {"version": 38, "currency": 100, "unlocked_skills": ["slam", "spin_slash", "ice_lance"], "skill_levels": {"slam": 3}}
	var out: Dictionary = SaveData.migrate(old)
	assert_eq(out["currency"], 100 + 150 + 300)
	assert_eq(out["unlocked_skills"], ["spin_slash"])
	assert_eq(out["skill_levels"]["slam"], 3, "강화는 그대로")
	assert_eq(SaveData.migrate(out)["currency"], 550, "두 번 돌려주지 않음")
	for id in SaveData.NOW_FREE_SKILLS.keys() + SaveData.NOW_FREE_FUSED_SKILLS.keys():
		assert_eq((load("res://data/skills/%s.tres" % id) as SkillData).unlock_cost, 0, id)


func test_v40_refunds_fused_weapon_start_skills_once() -> void:
	var out: Dictionary = SaveData.migrate({"version": 40, "currency": 10, "unlocked_skills": ["spell_wave", "slam", "spirit_ring", "mana_edge"]})
	assert_eq(out["currency"], 10 + 270 + 320, "v39에서 이미 돌려준 것은 빼고")
	assert_eq(out["unlocked_skills"], ["slam", "mana_edge"])
	assert_eq(SaveData.migrate(out)["currency"], 600, "두 번 돌려주지 않음")


func test_single_arrows_pierce_at_least_like_the_bow_attack() -> void:
	var basic: SkillData = load("res://data/skills/bow_attack.tres")
	for id in ["throwing_dagger", "binding_arrow", "bleed_arrow", "retreat_shot", "pierce_arrow", "sniper_arrow"]:
		assert_gte((load("res://data/skills/%s.tres" % id) as SkillData).pierce_count, basic.pierce_count, id)


func test_v39_renames_skill_ids_everywhere() -> void:
	var old: Dictionary = {"version": 39, "unlocked_skills": ["gale_slash", "slash"], "skill_levels": {"poison_arrow": 4},
		"loadouts": {"bow": [{"skill": "poison_arrow", "rune": "poison"}]}, "stash": {"shards": {"frost_spike": 2}, "runes": {"ice": 1}}, "upgrade_fails": {"s:ice_lance": 2},
		"accessories": [{"id": "earring_swift", "uid": 1, "roll": 0.68507993221283, "opts": []}]}
	var before: String = str(old)
	var out: Dictionary = SaveData.migrate(old)
	assert_eq(out["unlocked_skills"], ["swift_slash", "slash"])
	assert_eq(out["skill_levels"], {"bleed_arrow": 4})
	assert_eq(out["loadouts"]["bow"][0], {"skill": "bleed_arrow", "rune": "poison"}, "룬 이름은 그대로")
	assert_eq(out["stash"]["shards"], {"mana_spike": 2})
	assert_eq(out["stash"]["runes"], {"ice": 1})
	assert_eq(out["upgrade_fails"], {"s:magic_lance": 2})
	assert_almost_eq(out["accessories"][0]["roll"], 0.68507993221283, 0.0000001)
	assert_eq(str(old), before, "원본은 그대로")
	for id in SaveData.RENAMED_SKILLS:
		assert_true(ResourceLoader.exists("res://data/skills/%s.tres" % SaveData.RENAMED_SKILLS[id]), id)


## 속성은 룬이 정한다. 고유 속성 스킬 말고는 스킬 데이터에 속성이 없다.
func test_only_locked_skills_have_an_element() -> void:
	for s in LoadoutSetup.all_skills(load("res://data/waves/run_default.tres")):
		assert_eq(s.element != null, s.element_locked, s.id)
