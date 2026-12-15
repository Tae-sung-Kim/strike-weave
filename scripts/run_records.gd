class_name RunRecords
extends RefCounted
# 순수 함수: 단계별 기록(로컬 기록판). 모드마다, 그리고 모드+무기마다 "깬 단계 하나당 한 줄"만 남기고 그 단계를 가장 빨리 깬 기록으로 갱신한다.
# 목록은 깬 단계가 높은 순. 온라인 순위는 만들지 않는다(CLAUDE.md).

const MAX_PER_MODE: int = 50
## 시간을 모르는 기록(옛 세이브)의 clear_time. 같은 단계에서는 시간을 아는 기록에 진다.
const UNKNOWN_TIME: float = -1.0


## 기록 한 줄. progress = 깬 단계(단계 모드) 또는 깬 보스 수. clear_time = 그 단계를 깨는 데 걸린 시간(초). kills = 그때까지 이번 판 처치 수.
static func make(weapon: String, tier: int, progress: int, clear_time: float, kills: int, victory: bool, date: String) -> Dictionary:
	return {"weapon": weapon, "tier": maxi(0, tier), "progress": maxi(0, progress), "time": clear_time if clear_time >= 0.0 else UNKNOWN_TIME, "kills": maxi(0, kills), "victory": victory, "date": date}


## 모드와 무기를 합친 기록 목록 키(무기별 목록).
static func weapon_key(mode: String, weapon: String) -> String:
	return "%s#%s" % [mode, weapon]


## a의 시간이 b보다 확실히 짧은가(모르는 시간은 아는 시간에 진다. 같으면 false = 먼저 한 기록이 남는다).
static func faster(a: Dictionary, b: Dictionary) -> bool:
	var ta: float = a["time"]
	var tb: float = b["time"]
	if ta < 0.0:
		return false
	return tb < 0.0 or ta < tb


## list(단계 높은 순)에 entry를 넣은 결과 {list, changed, replaced}. 같은 단계 줄이 없으면 새 줄, 있으면 entry가 더 빠를 때만 그 줄을 바꾼다. 원본 list는 바꾸지 않는다.
## 상위 max_count줄에 못 들면 바뀌지 않는다. replaced = 이미 있던 단계 줄을 더 빠른 기록으로 바꿈.
static func upsert(list: Array, entry: Dictionary, max_count: int = MAX_PER_MODE) -> Dictionary:
	var out: Array = list.duplicate(true)
	for i in out.size():
		if out[i]["progress"] == entry["progress"]:
			if not faster(entry, out[i]):
				return {"list": out, "changed": false, "replaced": false}
			out[i] = entry.duplicate(true)
			return {"list": out, "changed": true, "replaced": true}
	var at: int = out.size()
	for i in out.size():
		if entry["progress"] > out[i]["progress"]:
			at = i
			break
	if at >= max_count:
		return {"list": out, "changed": false, "replaced": false}
	out.insert(at, entry.duplicate(true))
	if out.size() > max_count:
		out.resize(max_count)
	return {"list": out, "changed": true, "replaced": false}


## 세이브에서 읽은 값을 정리한다(목록 키 → 기록 목록). 깨진 줄은 버리고, 같은 단계 줄은 가장 빠른 것 하나로 합치고, 정렬·개수 제한을 다시 맞춘다. 시간이 없는 옛 기록은 UNKNOWN_TIME.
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
					list = upsert(list, entry)["list"]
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
