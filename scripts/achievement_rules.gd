class_name AchievementRules
extends RefCounted
# 순수 함수: 업적 달성·진행도 계산. stats = {기록 이름: 값}, totals = {기록 이름: "전부"일 때의 목표(데이터 개수)}.

const BEST_STAGE: String = "best_stage"
const RUSH_CLEARS: String = "rush_clears"
## 이긴 보스 러시 중 가장 높은 각성(0 = 기본).
const RUSH_TIER: String = "rush_tier"
## 보스 러시 최고 기록(초, 0 = 없음).
const RUSH_TIME: String = "rush_time"
const RUN_KILLS: String = "run_kills"
const BEST_MULT: String = "best_mult"
const REACTIONS: String = "reactions"
const BOOST: String = "boost"
const TROPHY_ACCS: String = "trophy_accs"
const TROPHY_SKILLS: String = "trophy_skills"
const WEAPONS: String = "weapons"
const EARLY_FALL: String = "early_fall"
## 누적: 번 재화, 플레이 시간(초), 처치 수, 판 수, 장신구 조합 수.
const EARNED: String = "earned"
const PLAY_TIME: String = "play_time"
const TOTAL_KILLS: String = "total_kills"
const RUNS: String = "runs"
const FUSIONS: String = "fusions"
## 세이브에서 바로 세는 것(1 = 했다): 무기 최대 강화, 스킬 최대 강화, 스킬 옵션 해금, 옵션 2개 장신구, 보관 장신구 수.
const WEAPON_MAX: String = "weapon_max"
## 가장 높은 무기 강화 단계(세이브에서 계산), 깬 의뢰 수(누적).
const WEAPON_LEVEL: String = "weapon_level"
const QUESTS_DONE: String = "quests_done"
## 최대 강화한 무기 수("전부" 목표 = 무기 수).
const WEAPONS_MAXED: String = "weapons_maxed"
const SKILL_MAX: String = "skill_max"
const SKILL_OPTION: String = "skill_option"
const TWO_OPTIONS: String = "two_options"
const STORAGE: String = "storage"
## 전투: 완벽 회피 횟수(누적), 한 판 반응 횟수(최고), 피격 없이 보스 처치, 체력 10% 이하로 보스 처치. 숨은: 스킬 없이 평타만으로 웨이브 클리어, 장신구 없이 보스 러시 클리어.
const DODGES: String = "perfect_dodges"
const RUN_REACTIONS: String = "run_reactions"
const NO_HIT_BOSS: String = "no_hit_boss"
const LOW_HP_BOSS: String = "low_hp_boss"
const BASIC_ONLY: String = "basic_only"
const NO_GEAR_RUSH: String = "no_gear_rush"
## 무한 모드: 판 수, 최고 클리어 단계(세이브에서 계산), 1단계부터 시작한 한 판 클리어 단계, 한 판 처치, 1단계에서 쓰러짐.
const ENDLESS_RUNS: String = "endless_runs"
const ENDLESS_BEST: String = "endless_best"
const ENDLESS_FROM_ONE: String = "endless_from_one"
const ENDLESS_KILLS: String = "endless_kills"
const ENDLESS_EARLY: String = "endless_early"


## 업적이 보는 기록 값. 보스 러시 시간은 min_tier 이상 각성 기록 중 가장 빠른 것(각성별 기록 rush_time_<각성>).
static func stat_value(def: AchievementData, stats: Dictionary) -> float:
	if String(def.stat) != RUSH_TIME:
		return float(stats.get(String(def.stat), 0.0))
	var best: float = 0.0
	for key in stats:
		var k: String = String(key)
		if k.begins_with(RUSH_TIME + "_") and int(k.get_slice("_", 2)) >= def.min_tier:
			var t: float = float(stats[key])
			if t > 0.0 and (best <= 0.0 or t < best):
				best = t
	return best


static func target_of(def: AchievementData, totals: Dictionary) -> float:
	return def.target if def.target > 0.0 else float(totals.get(String(def.stat), 1))


static func is_done(def: AchievementData, stats: Dictionary, totals: Dictionary) -> bool:
	var value: float = stat_value(def, stats)
	var goal: float = target_of(def, totals)
	if def.lower_is_better:
		return value > 0.0 and value <= goal
	return value >= goal


## 0~1. 낮을수록 좋은 기록은 달성 전 0(기록 없음) 또는 목표 ÷ 기록.
static func progress(def: AchievementData, stats: Dictionary, totals: Dictionary) -> float:
	var value: float = stat_value(def, stats)
	var goal: float = target_of(def, totals)
	if def.lower_is_better:
		return 0.0 if value <= 0.0 else clampf(goal / value, 0.0, 1.0)
	return clampf(value / goal, 0.0, 1.0) if goal > 0.0 else 1.0


## 화면용 값 글자(시간은 분:초, 배율은 ×, 나머지는 정수).
static func value_text(stat: String, value: float) -> String:
	if stat == RUSH_TIME:
		var sec: int = roundi(value)
		return "%d:%02d" % [sec / 60, sec % 60]
	if stat == PLAY_TIME:
		return TranslationServer.translate("ACH_HOURS") % String.num(value / 3600.0, 1)
	if stat == BEST_MULT:
		return "×" + String.num(value, 1)
	return str(roundi(value))


## "지금 / 목표" 글자. 낮을수록 좋은 기록은 기록이 없으면 "-".
static func progress_text(def: AchievementData, stats: Dictionary, totals: Dictionary) -> String:
	var value: float = stat_value(def, stats)
	var now: String = "-" if def.lower_is_better and value <= 0.0 else value_text(String(def.stat), value)
	return "%s / %s" % [now, value_text(String(def.stat), target_of(def, totals))]


## 판이 끝났을 때 기록을 고친 새 stats(원본은 안 바꾼다). rush = 보스 러시, stage_mode = 단계 모드, stage_index = 판이 끝난 단계(0부터).
static func after_run(stats: Dictionary, rush: bool, stage_mode: bool, victory: bool, tier: int, clear_time: float, kills: int, stage_index: int) -> Dictionary:
	var out: Dictionary = stats.duplicate(true)
	out[RUN_KILLS] = maxi(int(out.get(RUN_KILLS, 0)), kills)
	out[RUNS] = float(out.get(RUNS, 0.0)) + 1.0
	if rush and victory:
		out[RUSH_CLEARS] = int(out.get(RUSH_CLEARS, 0)) + 1
		out[RUSH_TIER] = maxi(int(out.get(RUSH_TIER, 0)), tier)
		# 각성마다 따로 가장 빠른 기록(시간 업적은 정해진 각성 이상 기록만 본다).
		var key: String = "%s_%d" % [RUSH_TIME, tier]
		var best: float = float(out.get(key, 0.0))
		out[key] = clear_time if best <= 0.0 else minf(best, clear_time)
	if stage_mode and not victory and stage_index == 0:
		out[EARLY_FALL] = 1
	return out


## 무기별 최대 강화 업적의 기록 이름(max_ + 무기 id, 값 0/1).
static func weapon_max_key(weapon_id: StringName) -> String:
	return "max_" + String(weapon_id)


## 무한 모드 판이 끝났을 때 기록을 고친 새 stats. start = 시작 단계(1부터), cleared = 이번 판에 클리어한 가장 높은 단계, fell_first = 1단계에서 쓰러졌나(나가기·시간 초과로 넘긴 뒤는 false).
static func after_endless(stats: Dictionary, start: int, cleared: int, kills: int, fell_first: bool) -> Dictionary:
	var out: Dictionary = stats.duplicate(true)
	out[ENDLESS_RUNS] = float(out.get(ENDLESS_RUNS, 0.0)) + 1.0
	out[ENDLESS_KILLS] = maxi(int(out.get(ENDLESS_KILLS, 0)), kills)
	if start == 1:
		out[ENDLESS_FROM_ONE] = maxi(int(out.get(ENDLESS_FROM_ONE, 0)), cleared)
		if fell_first:
			out[ENDLESS_EARLY] = 1
	return out
