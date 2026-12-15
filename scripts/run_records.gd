class_name RunRecords
extends RefCounted
# 순수 함수: 판 기록(로컬 기록판). 모드마다, 그리고 모드+무기마다 상위 MAX_PER_MODE판만 남긴다. 온라인 순위는 만들지 않는다(CLAUDE.md).
# 순위 = 깬 단계가 높은 순 → 같으면 그 단계를 깬 시간이 짧은 순 → 같으면 처치가 많은 순.

const MAX_PER_MODE: int = 10
## 시간을 모르는 기록(옛 세이브)의 clear_time. 같은 단계에서는 항상 맨 아래.
const UNKNOWN_TIME: float = -1.0


## 기록 한 줄. progress = 깬 단계(단계 모드) 또는 깬 보스 수. clear_time = 마지막으로 깬 그 단계를 깨는 데 걸린 시간(초).
static func make(weapon: String, tier: int, progress: int, clear_time: float, kills: int, victory: bool, date: String) -> Dictionary:
	return {"weapon": weapon, "tier": maxi(0, tier), "progress": maxi(0, progress), "time": clear_time if clear_time >= 0.0 else UNKNOWN_TIME, "kills": maxi(0, kills), "victory": victory, "date": date}


## 모드와 무기를 합친 기록 목록 키(무기별 순위).
static func weapon_key(mode: String, weapon: String) -> String:
	return "%s#%s" % [mode, weapon]


## a가 b보다 위인가: 깬 단계가 높은 쪽, 같으면 시간이 짧은 쪽(모르는 시간은 맨 아래), 같으면 처치가 많은 쪽. 완전히 같으면 false(먼저 깬 기록이 위).
static func better(a: Dictionary, b: Dictionary) -> bool:
	if a["progress"] != b["progress"]:
		return a["progress"] > b["progress"]
	var ta: float = a["time"]
	var tb: float = b["time"]
	if ta != tb:
		if ta < 0.0:
			return false
		if tb < 0.0:
			return true
		return ta < tb
	return a["kills"] > b["kills"]


## list에서 entry와 같은 줄 하나를 뺀 새 목록(없으면 그대로).
static func without(list: Array, entry: Dictionary) -> Array:
	var out: Array = list.duplicate(true)
	var at: int = out.find(entry)
	if at >= 0:
		out.remove_at(at)
	return out


## list(위에서 아래 순서)에 entry를 넣은 새 목록과 순위(0부터, 상위에 못 들면 -1). 원본 list는 바꾸지 않는다.
static func insert(list: Array, entry: Dictionary, max_count: int = MAX_PER_MODE) -> Dictionary:
	var out: Array = list.duplicate(true)
	var at: int = out.size()
	for i in out.size():
		if better(entry, out[i]):
			at = i
			break
	if at >= max_count:
		return {"list": out, "rank": -1}
	out.insert(at, entry.duplicate(true))
	if out.size() > max_count:
		out.resize(max_count)
	return {"list": out, "rank": at}


## 세이브에서 읽은 값을 정리한다(목록 키 → 기록 목록). 깨진 줄은 버리고, 정렬·개수 제한을 다시 맞춘다. 시간이 없는 옛 기록은 UNKNOWN_TIME.
static func clean(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not raw is Dictionary:
		return out
	for key in raw:
		var list: Array = []
		if key is String and raw[key] is Array:
			for e in raw[key]:
				if e is Dictionary:
					var entry: Dictionary = make(str(e.get("weapon", "")), _int(e.get("tier")), _int(e.get("progress")), _time(e.get("time")), _int(e.get("kills")), e.get("victory") == true, str(e.get("date", "")))
					list = insert(list, entry)["list"]
			out[key] = list
	return out


## 초를 "분:초"로(모르면 "--:--").
static func time_text(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--"
	var total: int = roundi(seconds)
	return "%d:%02d" % [total / 60, total % 60]


static func _int(value: Variant) -> int:
	return maxi(0, int(value)) if value is int or value is float else 0


static func _time(value: Variant) -> float:
	return maxf(0.0, float(value)) if value is int or value is float else UNKNOWN_TIME
