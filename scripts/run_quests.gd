class_name RunQuests
extends RefCounted
# 책임: 의뢰 한 개의 진행(무엇을 낼지 정하기, 고른 것 기억, 이번 판에서 세기, 판 끝에 보상). RunManager.quests로 쓴다.
# 세이브 quests = {"offers": [{"id": 의뢰 id, "reward": "rune:<id>"·"shard:<id>"·"currency:<수>", "from": 어려운 의뢰를 세기 시작하는 단계(없으면 0)}], "last": 방금 깬 의뢰 id(바로 다시 안 나온다), "choice": ""(아직 안 고름) | "skip" | 의뢰 id, "count": 고른 의뢰의 지금까지 횟수}.
# 스킬을 바꿔 지금 못 깨게 된 제안은 지우지 않고 숨겨 둔다(스킬을 뺐다 끼워 다시 뽑지 못하게).
# 제안은 하나를 깨야 바뀐다. 고른 의뢰와 횟수는 깰 때까지 판이 바뀌어도 이어진다(다시 하기, 메인으로, 껐다 켜기). 취소하면 같은 제안에서 다시 고른다.

const LIST: QuestList = preload("res://data/quests/quests.tres")
const SKIP: String = "skip"
const CURRENCY_PREFIX: String = "currency:"

var quest: QuestData
## 보상 키(위 세이브 형식).
var reward: String = ""
var count: int = 0
## 이 단계부터 센다(0 = 어디서나).
var from_stage: int = 0
var done: bool = false
## 보상을 이미 넣었는가(단계를 깨고 이어 갈 때 먼저 받는다).
var _paid: bool = false
## 지금 창에 보일 제안.
var _visible: Array = []
## 의뢰가 있는 모드의 판이 진행 중인가(의뢰를 건너뛴 판도 true).
var _active: bool = false
var _basic_used: bool = false
var _hurt: bool = false
var _health_ratio: float = 1.0
## 지금 단계(단계가 없는 보스 러시는 0).
var _stage: int = 0
var _has_stages: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


func connect_events() -> void:
	Events.reaction_seen.connect(func(id: String) -> void: _add(QuestData.Kind.REACTION, quest != null and (quest.reaction_id == "" or quest.reaction_id == id)))
	Events.ground_reacted.connect(func() -> void:
		_add(QuestData.Kind.GROUND)
		# 화면에 같은 이름으로 뜨므로 "아무 속성 반응" 의뢰에도 센다.
		_add(QuestData.Kind.REACTION, quest != null and quest.reaction_id == ""))
	Events.enemy_slammed.connect(func() -> void: _add(QuestData.Kind.SLAM))
	Events.perfect_dodge.connect(func(_at: Vector2) -> void: _add(QuestData.Kind.DODGE))
	Events.combo_landed.connect(func(mult: float, _at: Vector2) -> void: _add(QuestData.Kind.COMBO, quest != null and mult >= quest.min_multiplier))
	Events.combo_boosted.connect(func(_chain: int, _level: int) -> void: _add(QuestData.Kind.BOOST))
	Events.wave_cleared.connect(func(_index: int) -> void:
		_add(QuestData.Kind.CLEAR_STAGE)
		_add(QuestData.Kind.CLEAN_STAGE, not _hurt)
		_add(QuestData.Kind.NO_BASIC_STAGE, not _basic_used)
		_add(QuestData.Kind.HEALTHY_STAGE, _health_ratio >= 0.5))
	Events.enemy_died.connect(func(data: EnemyData, _at: Vector2) -> void:
		_add(QuestData.Kind.KILLS)
		_add(QuestData.Kind.BOSS_NO_BASIC, data.is_boss and not _basic_used)
		_add(QuestData.Kind.CLEAN_BOSS, data.is_boss and not _hurt))
	Events.player_health_changed.connect(func(current: int, max_hp: int) -> void: _health_ratio = float(current) / maxi(1, max_hp))
	Events.basic_attack_used.connect(func() -> void: _basic_used = true)
	Events.player_hurt.connect(func(_amount: int) -> void: _hurt = true)
	Events.wave_started.connect(_on_wave_started)


## 판을 시작하기 전: 낼 의뢰를 정하고, 고르는 창을 열어야 하면 true. 고른 의뢰가 있으면 지금 스킬로 깰 수 없어도 묻지 않는다(쌓은 횟수를 지킨다. 바꾸려면 취소).
func prepare(mode: GameMode, slots: Array[SkillData], skills: Array[SkillData], run: RunData, table: ComboTable, start_stage: int) -> bool:
	if not mode.quests or SaveManager.best_stage_cleared() < LIST.unlock_stage:
		return false
	var every: int = mode.stage_spec.boss_every if mode.stage_spec != null else 0
	# 단계가 없는 모드(보스 러시)는 매번 보스다.
	var distance: int = posmod(-start_stage, every) if every > 0 else 0
	var possible: Array[QuestData] = LIST.items.filter(func(q: QuestData) -> bool: return QuestRules.feasible(q, slots, table, distance, LIST.boss_within))
	var best: int = SaveManager.best_stage_cleared()
	# 보스 러시는 지형과 졸개가 없고 보스는 밀려나지 않는다. 단계도 없어 어려운 의뢰를 세지 않는다.
	if mode.stage_spec == null:
		possible = possible.filter(func(q: QuestData) -> bool: return q.level != QuestData.Level.HARD and not q.kind in [QuestData.Kind.GROUND, QuestData.Kind.SLAM, QuestData.Kind.KILLS])
	var store: Dictionary = SaveManager.data["quests"]
	var kept: Array = store["offers"].filter(func(o: Dictionary) -> bool: return LIST.find(o["id"]) != null and _valid_reward(o["reward"], run))
	# 규칙이 바뀌기 전에 저장된 의뢰도 맞춘다: 쉬운 의뢰는 재화, 어려운 의뢰는 세는 단계.
	for o: Dictionary in kept:
		var q: QuestData = LIST.find(o["id"])
		if q.reward == QuestData.Reward.CURRENCY and currency_of(o["reward"]) == 0:
			o["reward"] = CURRENCY_PREFIX + str(LIST.currency_for(q, best))
		if LIST.from_stage(q, best) > 0 and not o.has("from"):
			o["from"] = LIST.from_stage(q, best)
	# 어려운 의뢰는 지금 무기로 갈 수 있는 단계일 때만 보인다.
	var reach: int = SaveManager.unlocked_stage(RunManager.weapon_id())
	_visible = kept.filter(func(o: Dictionary) -> bool:
		var q: QuestData = LIST.find(o["id"])
		return q in possible and (q.level != QuestData.Level.HARD or (best >= LIST.hard_unlock_stage and reach >= o.get("from", 0))))
	possible = possible.filter(func(q: QuestData) -> bool: return q.level != QuestData.Level.HARD or (best >= LIST.hard_unlock_stage and reach >= LIST.from_stage(q, best)))
	if kept.any(func(o: Dictionary) -> bool: return o["id"] == store["choice"]) or (store["choice"] == SKIP and not _visible.is_empty()):
		store["offers"] = kept
		return false
	var taken: Array[StringName] = [StringName(store.get("last", ""))]
	var shown: Array[QuestData] = []
	for o in _visible:
		shown.append(LIST.find(o["id"]))
	for o in kept:
		taken.append(StringName(o["id"]))
	for q in QuestRules.roll(possible, taken, LIST.offer_count - _visible.size(), _rng, shown):
		var offer: Dictionary = {"id": String(q.id), "reward": _roll_reward(q, skills, run)}
		if LIST.from_stage(q, best) > 0:
			offer["from"] = LIST.from_stage(q, best)
		kept.append(offer)
		_visible.append(offer)
	store["offers"] = kept
	store["choice"] = ""
	store["count"] = 0
	SaveManager.save()
	return not _visible.is_empty()


## 스킬을 바꿨다 되돌리면 숨겨 둔 제안까지 다시 보일 수 있어 앞에서부터 정해진 수만 낸다.
func offers() -> Array:
	return _visible.slice(0, LIST.offer_count)


## 건너뛰기만 잊는다(메인에서 시작하면 다시 묻는다). 고른 의뢰는 그대로 둔다.
func forget_skip() -> void:
	if SaveManager.data["quests"]["choice"] == SKIP:
		SaveManager.data["quests"]["choice"] = ""


## 진행 중인 의뢰를 취소한다(횟수도 사라진다). 이번 판은 의뢰 없이 이어 가고, 다음에 시작할 때 다시 고른다. 이미 깬 의뢰는 그대로 둔다.
func cancel() -> void:
	if quest == null or done:
		return
	quest = null
	SaveManager.data["quests"]["choice"] = ""
	SaveManager.data["quests"]["count"] = 0
	SaveManager.save()
	Events.quest_progressed.emit(null, 0, false)


## 새로 고른 의뢰 id(또는 SKIP)를 기억한다. 횟수는 0부터.
func choose(id: String) -> void:
	SaveManager.data["quests"]["choice"] = id
	SaveManager.data["quests"]["count"] = 0
	SaveManager.save()


## 아레나가 준비됐을 때: 고른 의뢰를 지난번 횟수부터 이어 센다.
func begin(mode: GameMode, run: RunData) -> void:
	quest = null
	reward = ""
	count = 0
	done = false
	_paid = false
	from_stage = 0
	_has_stages = mode.stage_spec != null
	_active = mode.quests
	if not _active:
		return
	for o in SaveManager.data["quests"]["offers"]:
		if o["id"] == SaveManager.data["quests"]["choice"]:
			quest = LIST.find(o["id"])
			reward = o["reward"]
			from_stage = o.get("from", 0)
	if not _valid_reward(reward, run):
		quest = null
	if quest != null:
		count = SaveManager.data["quests"]["count"]
		done = count >= quest.target


## 아직 못 깬 의뢰를 하는 중인가.
func is_running() -> bool:
	return quest != null and not done


## 깬 의뢰의 보상을 보관함에 넣고 제안을 비운다. 한 번만(파일 저장은 부르는 쪽).
func pay() -> void:
	if not _active or not done or _paid:
		return
	_paid = true
	var stats: Dictionary = SaveManager.data["achievements"]["stats"]
	stats[AchievementRules.QUESTS_DONE] = float(stats.get(AchievementRules.QUESTS_DONE, 0.0)) + 1.0
	if currency_of(reward) > 0:
		SaveManager.add_currency(currency_of(reward))
	else:
		SaveManager.add_drops([find_reward(reward, RunManager.RUN)])
	SaveManager.data["quests"] = {"offers": [], "choice": "", "count": 0, "last": String(quest.id)}


## 판이 끝났다(쓰러짐·나가기·그만두기). 깼으면 보상을 보관함에 넣는다(파일 저장은 부르는 쪽).
## 결과 화면용 {"count", "target", "done", "reward"}. 의뢰가 없던 판이면 빈 값.
func finish() -> Dictionary:
	if not _active:
		return {}
	pay()
	_active = false
	var out: Dictionary = {}
	if quest != null:
		out = {"count": count, "target": quest.target, "done": done, "reward": reward}
	quest = null
	return out


## 의뢰 내용 글자. 세는 단계가 있으면 뒤에 붙인다.
static func label_of(q: QuestData, from: int) -> String:
	return q.label() + (" " + TranslationServer.translate("QUEST_FROM") % from if from > 0 else "")


## 메인 화면에 보일 고른 의뢰 한 줄. 없으면 빈 글자.
static func chosen_line(run: RunData) -> String:
	var store: Dictionary = SaveManager.data["quests"]
	for o: Dictionary in store["offers"]:
		var q: QuestData = LIST.find(o["id"])
		if o["id"] == store["choice"] and q != null and _valid_reward(o["reward"], run):
			return "%s  ·  %s" % [TranslationServer.translate("HUD_QUEST") % [label_of(q, o.get("from", 0)), store["count"], q.target], TranslationServer.translate("QUEST_REWARD") % QuestDialog.reward_text(o["reward"], run)]
	return ""


## 재화 보상이면 그 수, 아니면 0.
static func currency_of(key: String) -> int:
	return clampi(key.trim_prefix(CURRENCY_PREFIX).to_int(), 0, SaveData.MAX_VALUE) if key.begins_with(CURRENCY_PREFIX) else 0


static func _valid_reward(key: String, run: RunData) -> bool:
	return currency_of(key) > 0 or find_reward(key, run) != null


static func find_reward(key: String, run: RunData) -> Resource:
	var id: StringName = StringName(key.get_slice(":", 1))
	if key.begins_with("rune:"):
		for e in run.drop_runes:
			if e.id == id:
				return e
	elif key.begins_with("shard:"):
		for s in LoadoutSetup.all_skills(run):
			if s.id == id:
				return s
	return null


func _roll_reward(q: QuestData, skills: Array[SkillData], run: RunData) -> String:
	if q.reward == QuestData.Reward.CURRENCY:
		return CURRENCY_PREFIX + str(LIST.currency_for(q, SaveManager.best_stage_cleared()))
	if q.reward == QuestData.Reward.SHARD and not skills.is_empty():
		return "shard:" + String(skills[_rng.randi_range(0, skills.size() - 1)].id)
	return "rune:" + String(run.drop_runes[_rng.randi_range(0, run.drop_runes.size() - 1)].id)


func _on_wave_started(index: int, _total: int, _wave: WaveData) -> void:
	_stage = index + 1 if _has_stages else 0
	_basic_used = false
	_hurt = false
	Events.quest_progressed.emit(quest, count, done)


func _add(kind: QuestData.Kind, ok: bool = true) -> void:
	if RunManager.training or not _active or quest == null or done or quest.kind != kind or not ok or _stage < from_stage:
		return
	count += 1
	SaveManager.data["quests"]["count"] = count
	done = count >= quest.target
	Events.quest_progressed.emit(quest, count, done)
