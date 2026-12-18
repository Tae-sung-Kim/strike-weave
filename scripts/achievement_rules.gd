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


static func target_of(def: AchievementData, totals: Dictionary) -> float:
	return def.target if def.target > 0.0 else float(totals.get(String(def.stat), 1))


static func is_done(def: AchievementData, stats: Dictionary, totals: Dictionary) -> bool:
	var value: float = float(stats.get(String(def.stat), 0.0))
	var goal: float = target_of(def, totals)
	if def.lower_is_better:
		return value > 0.0 and value <= goal
	return value >= goal


## 0~1. 낮을수록 좋은 기록은 달성 전 0(기록 없음) 또는 목표 ÷ 기록.
static func progress(def: AchievementData, stats: Dictionary, totals: Dictionary) -> float:
	var value: float = float(stats.get(String(def.stat), 0.0))
	var goal: float = target_of(def, totals)
	if def.lower_is_better:
		return 0.0 if value <= 0.0 else clampf(goal / value, 0.0, 1.0)
	return clampf(value / goal, 0.0, 1.0) if goal > 0.0 else 1.0


## 화면용 값 글자(시간은 분:초, 배율은 ×, 나머지는 정수).
static func value_text(stat: String, value: float) -> String:
	if stat == RUSH_TIME:
		var sec: int = roundi(value)
		return "%d:%02d" % [sec / 60, sec % 60]
	if stat == BEST_MULT:
		return "×" + String.num(value, 1)
	return str(roundi(value))


## "지금 / 목표" 글자. 낮을수록 좋은 기록은 기록이 없으면 "-".
static func progress_text(def: AchievementData, stats: Dictionary, totals: Dictionary) -> String:
	var value: float = float(stats.get(String(def.stat), 0.0))
	var now: String = "-" if def.lower_is_better and value <= 0.0 else value_text(String(def.stat), value)
	return "%s / %s" % [now, value_text(String(def.stat), target_of(def, totals))]


## 판이 끝났을 때 기록을 고친 새 stats(원본은 안 바꾼다). rush = 보스 러시, stage_mode = 단계 모드, stage_index = 판이 끝난 단계(0부터).
static func after_run(stats: Dictionary, rush: bool, stage_mode: bool, victory: bool, tier: int, clear_time: float, kills: int, stage_index: int) -> Dictionary:
	var out: Dictionary = stats.duplicate(true)
	out[RUN_KILLS] = maxi(int(out.get(RUN_KILLS, 0)), kills)
	if rush and victory:
		out[RUSH_CLEARS] = int(out.get(RUSH_CLEARS, 0)) + 1
		out[RUSH_TIER] = maxi(int(out.get(RUSH_TIER, 0)), tier)
		var best: float = float(out.get(RUSH_TIME, 0.0))
		out[RUSH_TIME] = clear_time if best <= 0.0 else minf(best, clear_time)
	if stage_mode and not victory and stage_index == 0:
		out[EARLY_FALL] = 1
	return out
