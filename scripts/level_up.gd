class_name LevelUp
extends RefCounted
# 순수 함수: 경험치·레벨 계산, 레벨업 선택지 만들기와 적용. 상태는 부르는 쪽(RunManager)이 가진다.

enum Kind { NEW_SKILL, DAMAGE, COOLDOWN, OPTION }


## 선택지 하나. skill은 새 스킬이면 원본(풀의 .tres), 강화면 칸에 있는 복사본.
class Choice:
	var kind: Kind
	var skill: SkillData
	## Kind.OPTION일 때 고를 옵션.
	var option: SkillOption

	func _init(k: Kind, s: SkillData, o: SkillOption = null) -> void:
		kind = k
		skill = s
		option = o


static func xp_to_next(level: int, run: RunData) -> int:
	return maxi(1, run.xp_base + run.xp_step * (level - 1))


## 경험치를 더한 결과 [레벨, 남은 경험치, 오른 레벨 수]. 넘치면 여러 레벨이 오른다.
static func add_xp(level: int, xp: int, amount: int, run: RunData) -> Array[int]:
	var gained: int = 0
	xp += amount
	while xp >= xp_to_next(level, run):
		xp -= xp_to_next(level, run)
		level += 1
		gained += 1
	return [level, xp, gained]


## 후보(안 가진 새 스킬, 강화가 max 미만인 가진 스킬의 대미지·쿨타임, 아직 안 고른 스킬 옵션) 중 랜덤 choice_count개, 중복 없음.
## 칸이 다 차 있어도 새 스킬은 나온다(고르면 교체할 칸을 정한다). pool = 새 스킬 후보(해금된 것만, 비어 있으면 새 스킬 없음).
static func make_choices(slots: Array[SkillData], upgrades: Dictionary, run: RunData, rng: RandomNumberGenerator, pool: Array[SkillData]) -> Array[Choice]:
	var owned: Dictionary = {}
	var candidates: Array[Choice] = []
	for s in slots:
		if s != null:
			owned[s.id] = true
			if upgrades.get(s.id, 0) < run.max_upgrades:
				# 막기처럼 대미지가 없는 스킬은 대미지 강화를 내지 않는다.
				if s.damage_multiplier > 0.0:
					candidates.append(Choice.new(Kind.DAMAGE, s))
				candidates.append(Choice.new(Kind.COOLDOWN, s))
			for o in s.options:
				if o != null and not upgrades.has(option_key(s, o)):
					candidates.append(Choice.new(Kind.OPTION, s, o))
	for s in pool:
		if s != null and not owned.has(s.id):
			candidates.append(Choice.new(Kind.NEW_SKILL, s))
	# Fisher-Yates로 섞고 앞에서 자른다(rng를 받아 테스트에서 고정할 수 있게).
	for i in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Choice = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	candidates.resize(mini(candidates.size(), run.choice_count))
	return candidates


## 칸이 다 차 있어 새 스킬을 넣으려면 교체할 칸을 골라야 하는가.
static func needs_slot(choice: Choice, slots: Array[SkillData]) -> bool:
	return choice.kind == Kind.NEW_SKILL and not slots.has(null)


## 선택을 적용한다. 새 스킬은 복사본을 slot 칸에 넣는다(-1이면 첫 빈 칸). 버린 스킬의 강화 기록은 지운다.
## 원본 .tres는 바꾸지 않는다. 강화는 칸의 복사본을 고친다.
static func apply(choice: Choice, slots: Array[SkillData], upgrades: Dictionary, run: RunData, slot: int = -1) -> void:
	match choice.kind:
		Kind.NEW_SKILL:
			var i: int = slot if slot >= 0 and slot < slots.size() else slots.find(null)
			if i < 0:
				return
			if slots[i] != null:
				upgrades.erase(slots[i].id)
			slots[i] = choice.skill.duplicate()
		Kind.DAMAGE:
			choice.skill.damage_multiplier *= 1.0 + run.upgrade_damage_step
			upgrades[choice.skill.id] = upgrades.get(choice.skill.id, 0) + 1
		Kind.OPTION:
			choice.option.apply_to(choice.skill)
			upgrades[option_key(choice.skill, choice.option)] = 1
		Kind.COOLDOWN:
			choice.skill.cooldown *= 1.0 - run.upgrade_cooldown_step
			upgrades[choice.skill.id] = upgrades.get(choice.skill.id, 0) + 1


static func describe(choice: Choice, run: RunData) -> String:
	match choice.kind:
		Kind.NEW_SKILL:
			return TranslationServer.translate("LEVELUP_NEW") % choice.skill.title()
		Kind.OPTION:
			return TranslationServer.translate("LEVELUP_OPTION") % [choice.skill.title(), TranslationServer.translate(choice.option.display_name), TranslationServer.translate(choice.option.description)]
		Kind.DAMAGE:
			return TranslationServer.translate("LEVELUP_DAMAGE") % [choice.skill.title(), roundi(run.upgrade_damage_step * 100.0)]
		_:
			return TranslationServer.translate("LEVELUP_COOLDOWN") % [choice.skill.title(), roundi(run.upgrade_cooldown_step * 100.0)]


## 고른 옵션을 upgrades에 적는 키(스킬 id + 옵션 id). 강화 횟수(max_upgrades)에는 세지 않는다.
static func option_key(skill: SkillData, option: SkillOption) -> StringName:
	return StringName("%s/%s" % [skill.id, option.id])
