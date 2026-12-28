extends GutTest
# 가이드: 탭마다 데이터에서 줄을 만들고, 번역 키가 남지 않으며, 화면이 열린다.

var _run: RunData = load("res://data/waves/run_default.tres")
var _table: ComboTable = load("res://data/skills/combo_table.tres")
var _orig_locale: String


func before_each() -> void:
	_orig_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("ko")


func after_each() -> void:
	TranslationServer.set_locale(_orig_locale)


func test_every_tab_has_lines_without_raw_keys() -> void:
	for i in GuideText.TABS.size():
		var lines: Array[Dictionary] = GuideText.section(i, _table, _run, RunManager.MODES)
		assert_gt(lines.size(), 1, GuideText.TABS[i])
		for l in lines:
			assert_false(l["text"].contains("GUIDE_") or l["text"].contains("TAG_") or l["text"].contains("ACC_"), "번역 안 된 키: %s" % l["text"])


func test_rule_tabs_are_summaries() -> void:
	var lines: Array[Dictionary] = GuideText.combos(_table)
	var mults: Dictionary = {}
	for r in _table.rules:
		mults[String.num(r.multiplier, 1)] = true
	assert_eq(lines.size(), 3 + GuideText.WEAPON_ORDERS.size() + mults.size(), "제목 둘 + 설명 + 무기 순서 + 배율마다 한 줄")
	var statuses: Dictionary = {}
	for r in _table.reactions:
		statuses[r.status_tag] = true
	assert_eq(GuideText.reactions(_table, _run).size(), 5 + statuses.size(), "설명 + 상태 제목·두 줄 + 반응 제목 + 상태마다 한 줄")
	var aff: Array[Dictionary] = GuideText.affinity(_table)
	assert_lt(aff.size(), _table.affinity_rules.size() + 1, "상성은 표보다 짧은 규칙으로")
	assert_string_contains(aff[1]["text"], "×1.5")


func test_gear_lists_every_accessory_and_affix() -> void:
	var lines: Array[Dictionary] = GuideText.gear(_run, AccessoryBonus.RULES)
	var elements: int = AccessoryBonus.RULES.affixes.filter(func(a: AccessoryAffix) -> bool: return a.stat == AccessoryBonus.ELEMENT_DAMAGE).size()
	assert_eq(lines.size(), 3 + 3 + _run.accessories.size() + 1 + AccessoryBonus.RULES.affixes.size() - elements + 1, "속성 스킬 대미지 옵션은 한 줄로")
	assert_string_contains(lines[-1]["text"], tr("ELEMENT_POISON"), "마지막 줄에 속성들이 모두")


func test_range_text() -> void:
	assert_eq(AccessoryBonus.range_text(AccessoryBonus.DAMAGE, 0.03, 0.12), "대미지 +3.0~12.0%")


func test_screen_opens_and_switches_tabs() -> void:
	var screen: GuideScreen = (load("res://scenes/ui/guide_screen.tscn") as PackedScene).instantiate() as GuideScreen
	add_child_autofree(screen)
	screen.open()
	assert_true(screen.visible)
	assert_gt(screen.list.get_child_count(), 0)
	screen._tabs.select(GuideText.TABS.find("GUIDE_TAB_GEAR"))
	screen._redraw()
	assert_gt(screen.list.get_child_count(), _run.accessories.size())
	screen.close()
	assert_false(screen.visible)


func test_awaken_rules_follow_tier() -> void:
	var m: GameMode = load("res://data/modes/boss_rush.tres")
	assert_eq(GuideText.awaken_rules(m, 0), tr("AWAKEN_RULE_NONE"))
	assert_eq(GuideText.awaken_rules(m, m.awaken_mixed_from), tr("AWAKEN_RULE_MIXED"))
	assert_eq(GuideText.awaken_rules(m, m.awaken_full_from), tr("AWAKEN_RULE_FULL"), "변종 전체가 절반을 대신한다")
	var top: String = GuideText.awaken_rules(m, m.boss_time_from)
	assert_eq(top.split(" · ").size(), 4, "변종·빠름·회복 없음·시간 제한")
	assert_string_contains(top, tr("AWAKEN_RULE_NO_HEAL"))
	assert_false(GuideText.awaken_rules(m, m.no_heal_from - 1).contains(tr("AWAKEN_RULE_NO_HEAL")))


func test_recommended_weapon_orders_really_pay_off() -> void:
	for o in GuideText.WEAPON_ORDERS:
		for i in o[1].size() - 1:
			var from: Array[StringName] = [o[1][i]]
			if o[0].has("WEAPON_BOW"):
				from.append(&"shot")  # 화살은 모두 사격
			var to: Array[StringName] = [o[1][i + 1]]
			assert_gt(SkillCombo.sequence_multiplier(from, to, 0.5, _table), 1.0, "%s %s → %s" % [o[0], from, to])


func test_growth_rows_match_loot_rule() -> void:
	var weapon: WeaponData = _run.weapons[0]
	var rows: Array[Dictionary] = GuideText.growth(_run).filter(func(l: Dictionary) -> bool: return l["kind"] == GuideText.ROW)
	assert_eq(rows.size(), weapon.bonus_levels.size(), "강화 구간마다 한 줄")
	var regex: RegEx = RegEx.create_from_string("\\d+")
	for r in rows:
		var n: Array = regex.search_all(r["text"]).map(func(m: RegExMatch) -> int: return int(m.get_string()))
		assert_eq(Loot.stage_scale(n[0], weapon.bonus_levels, n[1], _run), 1.0, r["text"])
		assert_eq(Loot.stage_scale(n[0], weapon.bonus_levels, n[2], _run), _run.loot_low_scale, r["text"])
		assert_eq(Loot.stage_scale(n[0], weapon.bonus_levels, n[3], _run), _run.loot_low_scale, r["text"])


func test_no_guide_line_is_wider_than_the_window() -> void:
	var screen: GuideScreen = (load("res://scenes/ui/guide_screen.tscn") as PackedScene).instantiate() as GuideScreen
	add_child_autofree(screen)
	var before: String = TranslationServer.get_locale()
	for lang in ["ko", "en"]:
		TranslationServer.set_locale(lang)
		screen.open()
		for i in GuideText.TABS.size():
			screen._tabs.select(i)
			screen._redraw()
			assert_lte(screen.list.get_combined_minimum_size().x, 552.0, "%s %s" % [lang, GuideText.TABS[i]])
	TranslationServer.set_locale(before)
