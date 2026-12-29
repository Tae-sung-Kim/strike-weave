class_name GuideText
extends RefCounted
# 책임: 가이드 창 탭마다 보여 줄 줄 목록을 데이터(.tres)에서 만든다. 스킬·반응·장신구를 추가하면 가이드도 저절로 바뀐다.
# 줄 = {"text": 글자, "kind": 종류}. 종류: HEAD(소제목), SUB(묶음 이름), TEXT(설명), GOOD(오르는 값), BAD(내리는 값), ROW(그냥 항목).

const HEAD: StringName = &"head"
const SUB: StringName = &"sub"
const TEXT: StringName = &"text"
const GOOD: StringName = &"good"
const BAD: StringName = &"bad"
const ROW: StringName = &"row"

## 탭 순서와 탭 이름(번역 키).
const TABS: Array[String] = ["GUIDE_TAB_BASICS", "GUIDE_TAB_SKILLS", "GUIDE_TAB_COMBO", "GUIDE_TAB_REACTION", "GUIDE_TAB_AFFINITY", "GUIDE_TAB_GROWTH", "GUIDE_TAB_GEAR", "GUIDE_TAB_MODES"]
## 조작 줄에 보여 줄 동작(스킬 1~5는 한 줄로 묶는다).
const CONTROL_ACTIONS: Array[StringName] = [&"move_to", &"attack", &"dodge"]
## 무기마다 알려 줄 콤보 순서(태그). 배율은 combo_table에 있고, 순서가 정말 이득인지는 테스트가 본다.
const WEAPON_ORDERS: Array[Array] = [
	[["WEAPON_DEFAULT"], [&"slash", &"thrust"]],
	[["WEAPON_BOW", "WEAPON_SNIPER"], [&"scatter", &"pierce", &"area", &"scatter"]],
	[["WEAPON_STAFF"], [&"magic", &"area"]],
	[["WEAPON_BATTLE_MAGE"], [&"blade", &"wave", &"dash", &"blade"]],
	[["WEAPON_SCEPTER"], [&"blade", &"shot", &"area", &"blade"]],
]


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
			return basics(table, run)
		1:
			return skill_kinds(run)
		2:
			return combos(table)
		3:
			return reactions(table, run)
		4:
			return affinity(table)
		5:
			return growth(run)
		6:
			return gear(run, AccessoryBonus.RULES)
		_:
			return modes_text(modes, run)


## 첫 줄은 묶음 이름, 나머지는 설명인 글을 두 줄 항목으로 나눠 붙인다.
static func _add_block(out: Array[Dictionary], text: String) -> void:
	var at: int = text.find("\n")
	out.append(line(text.left(at), SUB))
	out.append(line(text.substr(at + 1), TEXT))


## 스킬 종류 5가지: 기본·조합·합성 무기 전용·보스 전리품·고유 속성. 숫자는 데이터에서 센다.
static func skill_kinds(run: RunData) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_SKILL_KINDS"), HEAD)]
	_add_block(out, _tr("GUIDE_KIND_BASIC"))
	_add_block(out, _tr("GUIDE_KIND_FUSION") % run.fusions.size())
	var recipe: WeaponRecipe = run.weapon_recipes[0] if not run.weapon_recipes.is_empty() else WeaponRecipe.new()
	_add_block(out, _tr("GUIDE_KIND_EXCLUSIVE") % [recipe.min_level, recipe.min_stage, NumberFormat.group(recipe.cost)])
	var trophy_shards: int = run.trophy_skills[0].trophy_shards if not run.trophy_skills.is_empty() else 0
	_add_block(out, _tr("GUIDE_KIND_TROPHY") % [run.trophy_skills.size(), trophy_shards])
	if not run.element_skills.is_empty():
		var e: SkillData = run.element_skills[0]
		_add_block(out, _tr("GUIDE_KIND_ELEMENT") % [run.element_skills.size(), e.trophy_shards, NumberFormat.group(e.unlock_cost)])
	_add_block(out, _tr("GUIDE_KIND_RUNE"))
	return out


## 기본: 조작 → 콤보 → 공격과 회피 → 전장 → 의뢰와 나가기.
static func basics(table: ComboTable, run: RunData) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_CONTROLS"), HEAD)]
	for action in CONTROL_ACTIONS:
		out.append(line("%s: %s" % [_tr("KEYACT_" + String(action).to_upper()), key_text(action)]))
	var skill_keys: PackedStringArray = []
	for i in 5:
		skill_keys.append(key_text(StringName("skill_%d" % (i + 1))))
	out.append(line(_tr("GUIDE_SKILL_KEYS") % " / ".join(skill_keys)))
	out.append(line(_tr("GUIDE_PAUSE")))
	out.append(line(_tr("GUIDE_HEAD_COMBO"), HEAD))
	out.append(line(_tr("GUIDE_COMBO_BODY") % String.num(table.chain_time, 1), TEXT))
	out.append(line(_tr("GUIDE_MULT_RANGE") % [String.num(table.min_multiplier, 1), String.num(table.max_multiplier, 1)], TEXT))
	out.append(line(_tr("GUIDE_BOOST") % table.boost_from_chain, TEXT))
	if table.bonus_cooldown_ratio > 0.0:
		out.append(line(_tr("GUIDE_COMBO_CUT") % [roundi(table.bonus_cooldown_ratio * 100.0), String.num(table.bonus_cooldown_gap, 1)], GOOD))
	out.append(line(_tr("GUIDE_HEAD_FIGHT"), HEAD))
	out.append(line(_tr("GUIDE_BASIC_ATTACK"), TEXT))
	out.append(line(_tr("GUIDE_NO_RUNE") % roundi((table.no_rune_damage_scale - 1.0) * 100.0), TEXT))
	out.append(line(_tr("GUIDE_DODGE"), TEXT))
	out.append(line(_tr("GUIDE_HEAD_GROUND"), HEAD))
	out.append(line(_tr("GUIDE_GROUND"), TEXT))
	out.append(line(_tr("GUIDE_HEAD_QUEST"), HEAD))
	out.append(line(_tr("GUIDE_QUEST"), TEXT))
	out.append(line(_tr("GUIDE_QUIT"), TEXT))
	return out


## 강화·드랍: 무기 강화 규칙과, 강화 구간마다 아이템이 온전히 나오는 단계 · 줄어서 나오는 단계(Loot.stage_scale과 같은 표).
static func growth(run: RunData) -> Array[Dictionary]:
	var weapon: WeaponData = run.weapons[0]
	var out: Array[Dictionary] = [line(_tr("GUIDE_HEAD_UPGRADE"), HEAD)]
	out.append(line(_tr("GUIDE_UPGRADE") % [weapon.max_level, "·".join(Array(weapon.bonus_levels)), weapon.drop_from_level, "·".join(Array(weapon.hold_levels)), roundi(run.pity_step * 100.0), roundi(run.pity_cap * 100.0)], TEXT))
	out.append(line(_tr("GUIDE_HEAD_DROPS"), HEAD))
	out.append(line(_tr("GUIDE_DROPS_INTRO") % roundi(run.loot_low_scale * 100.0), TEXT))
	var low: int = 1
	for i in weapon.bonus_levels.size():
		var full: int = run.loot_full_stages[i]
		out.append(line(_tr("GUIDE_DROPS_ROW") % [weapon.bonus_levels[i], full, low, full - 1]))
		low = full
	return out


## 순서 콤보: 무기별 추천 순서 → 배율마다 한 줄("×2.0  빙결 → 강타 · 공중 → 아무 스킬"), 높은 배율부터. 오르면 초록, 내리면 빨강.
static func combos(table: ComboTable) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_COMBO_WEAPONS"), HEAD)]
	for o in WEAPON_ORDERS:
		out.append(line("%s: %s" % [" · ".join(o[0].map(_tr)), " → ".join(o[1].map(_tag))]))
	out.append(line(_tr("GUIDE_COMBO_MULTS"), HEAD))
	out.append(line(_tr("GUIDE_COMBO_INTRO"), TEXT))
	var by_mult: Dictionary = {}
	for r in table.rules:
		var key: String = String.num(r.multiplier, 1)
		if not by_mult.has(key):
			by_mult[key] = PackedStringArray()
		by_mult[key].append("%s → %s" % [_tag(r.from_tag), _tag(r.to_tag)])
	var keys: Array = by_mult.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return a.to_float() > b.to_float())
	for k: String in keys:
		out.append(line("×%s   %s" % [k, "  ·  ".join(by_mult[k])], GOOD if k.to_float() > 1.0 else BAD))
	return out


## 속성 반응: 설명 → "속성이 남기는 상태"(세 개씩 한 줄) → "반응"(상태마다 한 줄, 대미지가 오르는 반응만 배율).
static func reactions(table: ComboTable, run: RunData) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_REACTION_INTRO"), TEXT)]
	var causes: PackedStringArray = []
	for e in run.drop_runes:
		for fx in e.effects:
			if fx != null and fx.tag != &"":
				causes.append("%s → %s" % [_tag(e.tag), _tag(fx.tag)])
	if not causes.is_empty():
		out.append(line(_tr("GUIDE_REACTION_CAUSES"), HEAD))
		for i in range(0, causes.size(), 3):
			out.append(line("  ·  ".join(causes.slice(i, i + 3))))
	out.append(line(_tr("GUIDE_REACTION_LIST"), HEAD))
	var by_status: Dictionary = {}
	for r in table.reactions:
		if not by_status.has(r.status_tag):
			by_status[r.status_tag] = PackedStringArray()
		by_status[r.status_tag].append(_tag(r.element_tag) + (" ×%s" % String.num(r.multiplier, 1) if r.multiplier > 1.0 else ""))
	for status in by_status:
		out.append(line(_tr("GUIDE_REACTION_ROW") % [_tag(status), ",  ".join(by_status[status])], GOOD))
	return out


## 속성 상성: 이기는 관계를 공격 속성마다 한 줄로, 거꾸로 맞히면 약해지는 규칙은 한 줄로. 거꾸로가 아닌 약점은 따로 적는다.
static func affinity(table: ComboTable) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_AFFINITY_INTRO"), TEXT)]
	var strong: Dictionary = {}
	var strong_mult: float = 1.0
	var reverse_mult: float = 1.0
	var others: Array[ComboRule] = []
	for r in table.affinity_rules:
		if r.multiplier > 1.0:
			if not strong.has(r.from_tag):
				strong[r.from_tag] = PackedStringArray()
			strong[r.from_tag].append(_tag(r.to_tag))
			strong_mult = r.multiplier
	for r in table.affinity_rules:
		if r.multiplier < 1.0:
			if strong.has(r.to_tag) and (strong[r.to_tag] as PackedStringArray).has(_tag(r.from_tag)):
				reverse_mult = r.multiplier
			else:
				others.append(r)
	for from in strong:
		out.append(line(_tr("GUIDE_AFFINITY_STRONG") % [_tag(from), "·".join(strong[from]), String.num(strong_mult, 1)], GOOD))
	if reverse_mult < 1.0:
		out.append(line(_tr("GUIDE_AFFINITY_REVERSE") % String.num(reverse_mult, 1), BAD))
	for r in others:
		out.append(line(_tr("GUIDE_AFFINITY_ROW") % [_tag(r.from_tag), _tag(r.to_tag), String.num(r.multiplier, 2)], BAD))
	return out


## 장신구: 부위마다 장신구와 기본 능력치 범위, 추가 옵션 범위, 판매·조합·보관 규칙.
static func gear(run: RunData, rules: AccessoryRules) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line(_tr("GUIDE_GEAR_INTRO") % [rules.drop_options_min, rules.drop_options_max, rules.rare_options_min, rules.rare_options_max], TEXT)]
	out.append(line(_tr("GUIDE_GEAR_RULES") % [rules.sell_price, rules.trophy_sell_price, rules.fuse_count, rules.fuse_cost, _pct(rules.fuse_roll_keep), rules.max_items], TEXT))
	var last: int = run.accessory_cap_stages.size() - 1
	out.append(line(_tr("GUIDE_GEAR_STAGE") % [run.accessory_cap_stages[0], roundi(run.accessory_caps[0] * 100.0), run.accessory_cap_stages[last], roundi(run.accessory_caps[last] * 100.0)], TEXT))
	for slot in AccessoryBonus.KEYS.size():
		out.append(line(_tr("ACC_SLOT_" + AccessoryBonus.KEYS[slot].to_upper()), HEAD))
		for acc in run.accessories:
			if acc.slot == slot:
				var name: String = _tr("ACC_TROPHY_TAG") % acc.name_text() if acc.boss_trophy else acc.name_text()
				out.append(line("%s: %s" % [name, AccessoryBonus.range_text(acc.stat, acc.value_min, acc.value_max)], GOOD if acc.boss_trophy else ROW))
	out.append(line(_tr("GUIDE_GEAR_AFFIXES"), HEAD))
	# 속성 스킬 대미지는 범위가 같으면 한 줄로(불·물·번개… 스킬 대미지).
	var elements: PackedStringArray = []
	var element_affix: AccessoryAffix = null
	for a in rules.affixes:
		if a.stat == AccessoryBonus.ELEMENT_DAMAGE and (element_affix == null or (a.value_min == element_affix.value_min and a.value_max == element_affix.value_max)):
			element_affix = a
			elements.append(_tag(a.element))
		else:
			var text: String = AccessoryBonus.range_text(a.stat, a.value_min, a.value_max, a.element)
			# 흡혈은 상한을 같은 줄 아래에 붙인다.
			if a.stat == AccessoryBonus.LIFE_STEAL:
				text += "\n" + _tr("GUIDE_LIFE_STEAL") % [_pct(rules.life_steal_cap), _pct(rules.life_steal_hit_cap), _pct(rules.life_steal_boss_hit_cap), _pct(rules.life_steal_rate * 0.01)]
			out.append(line(text))
	if element_affix != null:
		var shown: String = AccessoryBonus.range_text(element_affix.stat, element_affix.value_min, element_affix.value_max, element_affix.element)
		out.append(line(shown.replace(_tag(element_affix.element), "·".join(elements))))
	return out


## 모드: 단계 모드, 무한 모드, 보스 러시(각성·전리품 확률).
static func modes_text(modes: Array[GameMode], run: RunData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in modes:
		out.append(line(_tr(m.display_name), HEAD))
		if m.endless:
			out.append(line(_tr("GUIDE_MODE_ENDLESS") % [m.unlock_after_stage, m.stage_spec.boss_every, roundi(m.loot_scale * 100.0)], TEXT))
		else:
			out.append(line(_tr("GUIDE_MODE_STAGE") if m.stage_spec != null else _tr("GUIDE_MODE_RUSH") % m.waves.size(), TEXT))
		if m.stage_spec != null:
			out.append(line(_tr("GUIDE_STAGE_TIME") % [String.num(m.stage_spec.spawn_interval, 1), roundi(m.stage_spec.time_margin), roundi(m.stage_spec.time_limit)], TEXT))
			out.append(line(_tr("GUIDE_STAGE_REWARD") % roundi(m.stage_spec.reward_per_stage * 100.0), TEXT))
		if m.element_shard_chance > 0.0:
			out.append(line(_tr("GUIDE_ELEMENT_SHARD" if m.stage_spec != null else "GUIDE_ELEMENT_SHARD_RUN") % [_pct(m.element_shard_chance), _pct(m.element_shard_pity_step), _pct(m.element_shard_pity_cap)], GOOD))
		if m.stage_spec != null:
			continue
		if m.tier_count > 0:
			out.append(line(_tr("GUIDE_AWAKEN") % [m.tier_count - 1, roundi(m.power_bonus(1, null) * 100.0), roundi(m.power_bonus(m.tier_count - 1, null) * 100.0), roundi(m.tier_reward_step * 100.0)], TEXT))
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
	return String.num(value * 100.0, 1).trim_suffix(".0")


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
