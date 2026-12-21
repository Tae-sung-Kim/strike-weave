class_name GuideText
extends RefCounted
# 책임: 가이드 창 탭마다 보여 줄 줄 목록을 데이터(.tres)에서 만든다. 스킬·반응·장신구를 추가하면 가이드도 저절로 바뀐다.
# 줄 = {"text": 글자, "kind": 종류}. 종류: HEAD(소제목), TEXT(설명), GOOD(오르는 값), BAD(내리는 값), ROW(그냥 항목).

const HEAD: StringName = &"head"
const TEXT: StringName = &"text"
const GOOD: StringName = &"good"
const BAD: StringName = &"bad"
const ROW: StringName = &"row"

## 탭 순서와 탭 이름(번역 키).
const TABS: Array[String] = ["GUIDE_TAB_BASICS", "GUIDE_TAB_SKILLS", "GUIDE_TAB_COMBO", "GUIDE_TAB_REACTION", "GUIDE_TAB_AFFINITY", "GUIDE_TAB_GEAR", "GUIDE_TAB_MODES"]
## 조작 줄에 보여 줄 동작(스킬 1~5는 한 줄로 묶는다).
const CONTROL_ACTIONS: Array[StringName] = [&"move_to", &"attack", &"dodge"]


static func line(text: String, kind: StringName = ROW) -> Dictionary:
	return {"text": text, "kind": kind}


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)


## 태그 이름. 규칙의 "*"는 아무 스킬.
static func _tag(tag: StringName) -> String:
	return _tr("GUIDE_ANY_TAG") if tag == SkillCombo.ANY else SkillData.tag_name(tag)


## 탭 번호의 줄 목록.
static func section(index: int, table: ComboTable, run: RunData, modes: Array[GameMode]) -> Array[Dictionary]:
	match index:
		0:
			return basics(table)
		1:
			return skill_kinds(run)
		2:
			return combos(table)
		3:
			return reactions(table)
		4:
			return affinity(table)
		5:
			return gear(run, AccessoryBonus.RULES)
		_:
			return modes_text(modes, run)


## 스킬 종류 5가지: 기본·조합·합성 무기 전용·보스 전리품·고유 속성. 숫자는 데이터에서 센다.
static func skill_kinds(run: RunData) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_SKILL_KINDS"), HEAD)]
	out.append(line(_tr("GUIDE_KIND_BASIC"), TEXT))
	out.append(line(_tr("GUIDE_KIND_FUSION") % run.fusions.size(), TEXT))
	out.append(line(_tr("GUIDE_KIND_EXCLUSIVE"), TEXT))
	var trophy_shards: int = run.trophy_skills[0].trophy_shards if not run.trophy_skills.is_empty() else 0
	out.append(line(_tr("GUIDE_KIND_TROPHY") % [run.trophy_skills.size(), trophy_shards], GOOD))
	if not run.element_skills.is_empty():
		var e: SkillData = run.element_skills[0]
		out.append(line(_tr("GUIDE_KIND_ELEMENT") % [run.element_skills.size(), e.trophy_shards, NumberFormat.group(e.unlock_cost)], GOOD))
	out.append(line(_tr("GUIDE_KIND_RUNE"), TEXT))
	return out

static func basics(table: ComboTable) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_CONTROLS"), HEAD)]
	for action in CONTROL_ACTIONS:
		out.append(line("%s: %s" % [_tr("KEYACT_" + String(action).to_upper()), key_text(action)]))
	var skill_keys: PackedStringArray = []
	for i in 5:
		skill_keys.append(key_text(StringName("skill_%d" % (i + 1))))
	out.append(line(_tr("GUIDE_SKILL_KEYS") % " / ".join(skill_keys)))
	out.append(line(_tr("GUIDE_PAUSE")))
	out.append(line(_tr("GUIDE_RULES"), HEAD))
	out.append(line(_tr("GUIDE_COMBO_BODY") % String.num(table.chain_time, 1), TEXT))
	out.append(line(_tr("GUIDE_MULT_RANGE") % [String.num(table.min_multiplier, 1), String.num(table.max_multiplier, 1)], TEXT))
	out.append(line(_tr("GUIDE_BOOST") % table.boost_from_chain, TEXT))
	out.append(line(_tr("GUIDE_NO_RUNE") % roundi((table.no_rune_damage_scale - 1.0) * 100.0), TEXT))
	out.append(line(_tr("GUIDE_BASIC_ATTACK"), TEXT))
	out.append(line(_tr("GUIDE_DODGE"), TEXT))
	return out


## 순서 콤보 표: 배율 높은 순. 1보다 크면 GOOD, 작으면 BAD.
static func combos(table: ComboTable) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_COMBO_INTRO"), TEXT)]
	var rules: Array[ComboRule] = table.rules.duplicate()
	rules.sort_custom(func(a: ComboRule, b: ComboRule) -> bool: return a.multiplier > b.multiplier)
	for r in rules:
		out.append(line("%s → %s  ×%s" % [_tag(r.from_tag), _tag(r.to_tag), String.num(r.multiplier, 2)], GOOD if r.multiplier > 1.0 else BAD))
	return out


## 속성 반응: "화상 + 물 → 증기 폭발 ×1.5 · 상태 지움 · 주변 퍼짐 · 감전".
static func reactions(table: ComboTable) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_REACTION_INTRO"), TEXT)]
	for r in table.reactions:
		var parts: PackedStringArray = ["%s + %s → %s ×%s" % [_tag(r.status_tag), _tag(r.element_tag), _tr(r.display_name), String.num(r.multiplier, 2)]]
		if r.consume_status:
			parts.append(_tr("GUIDE_R_CONSUME"))
		if r.radius > 0.0 and r.splash_ratio > 0.0:
			parts.append(_tr("GUIDE_R_SPLASH") % roundi(r.splash_ratio * 100.0))
		if r.splash_status != null:
			parts.append(_tr("GUIDE_R_STATUS") % _tag(r.splash_status.tag))
		out.append(line(" · ".join(parts), GOOD if r.multiplier >= 1.0 else BAD))
	return out


## 속성 상성: "불 공격 → 얼음 적 ×1.5".
static func affinity(table: ComboTable) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_AFFINITY_INTRO"), TEXT)]
	var rules: Array[ComboRule] = table.affinity_rules.duplicate()
	rules.sort_custom(func(a: ComboRule, b: ComboRule) -> bool: return a.multiplier > b.multiplier)
	for r in rules:
		out.append(line(_tr("GUIDE_AFFINITY_ROW") % [_tag(r.from_tag), _tag(r.to_tag), String.num(r.multiplier, 2)], GOOD if r.multiplier > 1.0 else BAD))
	return out


## 장신구: 부위마다 장신구와 기본 능력치 범위, 추가 옵션 범위, 판매·조합·보관 규칙.
static func gear(run: RunData, rules: AccessoryRules) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_GEAR_INTRO") % [rules.drop_options_min, rules.drop_options_max, rules.rare_options_min, rules.rare_options_max], TEXT)]
	out.append(line(_tr("GUIDE_GEAR_RULES") % [rules.sell_price, rules.trophy_sell_price, rules.fuse_count, rules.fuse_cost, rules.max_items], TEXT))
	for slot in AccessoryBonus.KEYS.size():
		out.append(line(_tr("ACC_SLOT_" + AccessoryBonus.KEYS[slot].to_upper()), HEAD))
		for acc in run.accessories:
			if acc.slot == slot:
				var name: String = _tr("ACC_TROPHY_TAG") % acc.name_text() if acc.boss_trophy else acc.name_text()
				out.append(line("%s: %s" % [name, AccessoryBonus.range_text(acc.stat, acc.value_min, acc.value_max)], GOOD if acc.boss_trophy else ROW))
	out.append(line(_tr("GUIDE_GEAR_AFFIXES"), HEAD))
	for a in rules.affixes:
		out.append(line(AccessoryBonus.range_text(a.stat, a.value_min, a.value_max, a.element)))
	return out


## 모드: 단계 모드와 보스 러시(각성·전리품 확률).
static func modes_text(modes: Array[GameMode], run: RunData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in modes:
		out.append(line(_tr(m.display_name), HEAD))
		out.append(line(_tr("GUIDE_MODE_STAGE") if m.stage_spec != null else _tr("GUIDE_MODE_RUSH") % m.waves.size(), TEXT))
		if m.element_shard_chance > 0.0:
			out.append(line(_tr("GUIDE_ELEMENT_SHARD") % [_pct(m.element_shard_chance), _pct(m.element_shard_pity_step), _pct(m.element_shard_pity_cap)], GOOD))
		if m.stage_spec != null:
			continue
		if m.tier_count > 0:
			out.append(line(_tr("GUIDE_AWAKEN") % [m.tier_count - 1, roundi(m.power_bonus(1, null) * 100.0), roundi(m.power_bonus(m.tier_count - 1, null) * 100.0)], TEXT))
			if m.awaken_mixed_from > 0:
				out.append(line(_tr("GUIDE_AWAKEN_BOSS") % [m.awaken_mixed_from, m.awaken_full_from], TEXT))
			if m.haste_from > 0:
				out.append(line(_tr("GUIDE_AWAKEN_RULES") % [m.haste_from, roundi(m.haste_ratio * 100.0), m.no_heal_from, m.boss_time_from, roundi(m.boss_time_limit)], TEXT))
		if m.boss_trophies:
			out.append(line(_tr("GUIDE_TROPHY") % [_pct(m.trophy_base_chance), _pct(m.trophy_step_chance), _pct(m.trophy_max_chance)], GOOD))
			var shards: int = run.trophy_skills[0].trophy_shards if not run.trophy_skills.is_empty() else 0
			out.append(line(_tr("GUIDE_SHARD") % [_pct(m.shard_base_chance), _pct(m.shard_step_chance), _pct(m.shard_max_chance), shards], GOOD))
	return out


static func _pct(value: float) -> String:
	return String.num(value * 100.0, 1)


## 동작에 걸린 입력 이름(키 또는 마우스 버튼). 없으면 "없음".
static func key_text(action: StringName) -> String:
	if not InputMap.has_action(action):
		return _tr("KEY_NONE")
	for event in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return key.as_text_physical_keycode() if key.physical_keycode != 0 else key.as_text_keycode()
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse != null:
			return _tr("KEY_MOUSE_%d" % mouse.button_index)
	return _tr("KEY_NONE")


## 고른 각성 단계에서 켜지는 규칙을 한 줄로(메인 화면). 켜진 것이 없으면 "추가 규칙 없음".
static func awaken_rules(m: GameMode, tier: int) -> String:
	var parts: PackedStringArray = []
	if GameMode.rule_on(m.awaken_full_from, tier):
		parts.append(_tr("AWAKEN_RULE_FULL"))
	elif GameMode.rule_on(m.awaken_mixed_from, tier):
		parts.append(_tr("AWAKEN_RULE_MIXED"))
	if GameMode.rule_on(m.haste_from, tier):
		parts.append(_tr("AWAKEN_RULE_HASTE") % roundi(m.haste_ratio * 100.0))
	if GameMode.rule_on(m.no_heal_from, tier):
		parts.append(_tr("AWAKEN_RULE_NO_HEAL"))
	if GameMode.rule_on(m.boss_time_from, tier):
		parts.append(_tr("AWAKEN_RULE_TIME") % roundi(m.boss_time_limit))
	return _tr("AWAKEN_RULE_NONE") if parts.is_empty() else " · ".join(parts)
